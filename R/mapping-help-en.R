#' List the targets of a mapping
#'
#' Lists the FHIR targets of a resource type with the text that [fhir_mapping()] expects, for
#' example `name[0].family`, `code.coding[0].code` or `valueQuantity.value`. Use it to find out
#' where each column of a table goes. The information comes from the definitions of FHIR R4 4.0.1
#' included in the package.
#'
#' Rows whose `type` starts with a lowercase letter (`string`, `code`, `dateTime`...) are targets
#' that can be used in a mapping. Rows whose `type` starts with an uppercase letter
#' (`CodeableConcept`, `Reference`, `BackboneElement`...) are objects. They are listed because they
#' tell whether the object is required, which resources it can point to and which codes it takes,
#' but a mapping has to use one of the fields inside them.
#'
#' Repeated fields are written with the index `[0]`; change it to add more entries. Elements such as
#' `value[x]` have one row per type, and `choice` gives the element they come from. Only one of
#' them can be used.
#'
#' Some targets are accepted by [fhir_mapping()] but not listed, to keep the table readable: the
#' content of extensions (`extension[0].url`, `extension[0].valueString`...), the `id` and the
#' extensions of inner objects, and the fields of `contained[0]`, which are those of the contained
#' type.
#'
#' @section Required fields:
#' `required` is `TRUE` only for what every resource needs: the field and all the objects around
#' it have a minimum of 1. A field with `min` 1 inside an optional object has `required = FALSE`,
#' because it is only needed if another field of that object is used. For example, `link[0].other` of
#' `Patient` is needed only in patients with a `link`. Two cases need attention:
#'
#' - If a required row has a value in `choice`, one of the rows with that `choice` is enough. The
#'   fields inside each option are not marked.
#' - If a required row is an object without required fields inside, such as `code` in `Observation`,
#'   any of its fields will do, for example `code.text` or `code.coding[0].code`. A `Reference`
#'   needs `reference`, `identifier` or `display`.
#'
#' `id` is optional in FHIR (`min` is 0), but it is marked as required because [fhir_mapping()]
#' always needs it. Profiles may require more fields.
#'
#' @param resource FHIR R4 resource type, one of [fhir_mapping_resources()].
#' @param depth How many objects can be opened to reach a field, from 0 to 5. With 0 only the
#'   fields of the resource are listed; `name[0].family` needs 1 and `code.coding[0].code` needs 2.
#'   Some types contain themselves, so there is always a limit.
#' @param required If `TRUE`, only the required rows are returned.
#'
#' @return A `data.frame` with one row per field, in the order of the FHIR definition, and columns:
#'   - `field`: text of the target.
#'   - `type`: FHIR type.
#'   - `min`, `max`: cardinality inside its parent object; `max` is text because it can be `"*"`.
#'   - `required`: whether every resource needs it.
#'   - `choice`: element with several types that the field belongs to, for example `value[x]`.
#'   - `references`: resource types allowed in a reference, separated by commas. `Resource` means any.
#'   - `value_set`: value set of its codes. `CodeableConcept` and `Coding` objects pass it to the
#'     `code` inside them.
#'   - `binding`: strength of that value set. The codes are only checked when it is `"required"`; see
#'     [fhir_mapping_codes()].
#' @seealso [fhir_mapping()], [fhir_mapping_codes()] and [fhir_mapping_check()].
#' @export
#' @examples
#' # What a prescription must have
#' fhir_mapping_fields("MedicationRequest", required = TRUE)[, c("field", "type", "choice")]
#'
#' # Where the name of a patient goes
#' fields <- fhir_mapping_fields("Patient")
#' fields[startsWith(fields$field, "name"), c("field", "type")]
fhir_mapping_fields <- function(resource, depth = 2, required = FALSE) {
  x <- api_en(fhir_mapa_campos(resource, profundidad = depth, obligatorios = required))
  rename_columns(x, c(campo = "field", tipo = "type", obligatorio = "required",
                      eleccion = "choice", referencias = "references",
                      valueset = "value_set"))
}

#' List the codes accepted by a field
#'
#' Gives the codes of a field with a required binding, which are the only ones that
#' [fhir_from_table()] accepts in it. Use it to recode a column before building the resources.
#'
#' The field can be the target itself (`gender`, `clinicalStatus.coding[0].code`) or the
#' `CodeableConcept` or `Coding` that holds the code (`clinicalStatus`). Indices are optional and do
#' not change the result. In a `CodeableConcept` or a `Coding`, `system` has to be mapped too, with
#' the value given here. In a field of type `code`, such as `gender`, only the code is mapped.
#'
#' There is an error if the field has no required binding, because then other codes are also
#' allowed, and if the schema included in the package does not list its codes. That happens with very
#' large or open value sets, such as media types (MIME), currencies or UCUM units.
#'
#' @inheritParams fhir_mapping_fields
#' @param field Target or object, for example `"status"`. See [fhir_mapping_fields()].
#'
#' @return A `data.frame` with columns `code` and `system`, one row per code.
#' @seealso [fhir_mapping_fields()], and [tx_expand()] to get other value sets from a terminology
#'   server.
#' @export
#' @examples
#' fhir_mapping_codes("Patient", "gender")
#' fhir_mapping_codes("Condition", "clinicalStatus")
fhir_mapping_codes <- function(resource, field) {
  rename_columns(api_en(fhir_mapa_codigos(resource, field)),
                 c(codigo = "code", sistema = "system"))
}

#' Check a table before building resources
#'
#' Looks for the rows of a table that [fhir_from_table()] would reject. That function stops at the
#' first problem; this one goes on and returns them together, so they can be fixed at once.
#'
#' The checks are those of [fhir_from_table()], done with the same code. If the result has no rows,
#' `fhir_from_table(data, mapping)` works with the same data and mapping; if it has rows, it fails.
#'
#' For each row with problems, the result gives the first one found, so there may be others in the
#' same row: check again after fixing the table. Missing, invalid and duplicated ids are always
#' reported, even if the row has another problem; in that case the row appears twice. When an id is
#' repeated, all the rows that share it are reported.
#'
#' The check stops after `max_errors` problems. If the result has that many rows, there may be more.
#' Each problem takes a few hundredths of a second, so asking for thousands of them is slow.
#'
#' Problems of the whole table, such as a missing column or repeated column names, give the same
#' error as [fhir_from_table()]. A wrong value in `constants` affects every row.
#'
#' @inheritParams fhir_mapping
#' @param max_errors Maximum number of problems to return. `Inf` returns all of them.
#'
#' @return A `data.frame` with one row per problem, in the order of `data`, and columns:
#'   - `row`: position of the row in `data`.
#'   - `id`: id of the resource, or `NA` if it is missing or not valid.
#'   - `field`: FHIR field with the problem; `NA` if it is not known. It is written without indices
#'     when the problem is found after building the resource.
#'   - `message`: what is wrong.
#' @seealso [fhir_mapping()], [fhir_mapping_fields()] and [fhir_mapping_codes()]. [fhir_validate()]
#'   checks profiles and terminology on a server.
#' @export
#' @examples
#' mapping <- fhir_mapping("Patient", c(id = "key", gender = "sex", birthDate = "born"))
#' data <- data.frame(key = c("p1", "p2", "p2", "p4"),
#'                    sex = c("female", "F", "male", "male"),
#'                    born = c("1990-05-01", "1985-03-12", "2001-07-30", "12/03/1985"))
#' fhir_mapping_check(data, mapping)
fhir_mapping_check <- function(data, mapping, max_errors = 100) {
  rename_columns(api_en(fhir_mapa_revisar(data, mapping, max_errores = max_errors)),
                 c(fila = "row", campo = "field", mensaje = "message"))
}
