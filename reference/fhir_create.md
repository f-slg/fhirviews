# Create, update and delete resources

- `fhir_create()` sends a new resource (`POST [base]/[type]`); the
  server assigns its id. A Bundle of type `transaction` or `batch` is
  sent to the base of the server (`POST [base]`), which processes it: it
  creates, updates or deletes each entry according to its `request`.

- `fhir_update()` replaces an existing resource
  (`PUT [base]/[type]/[id]`), or creates it with that id if the server
  allows it.

- `fhir_delete()` deletes it (`DELETE [base]/[type]/[id]`).

## Usage

``` r
fhir_create(con, resource)

fhir_update(con, resource)

fhir_delete(con, resource, id = NULL)
```

## Arguments

- con:

  Connection created with
  [`fhir_connect()`](https://f-slg.github.io/fhirviews/reference/fhir_connect.md).

- resource:

  To create or update: the resource as an R list, JSON text or the path
  to a JSON file. To delete: the resource type (`"Patient"`), a
  reference (`"Patient/123"`) or the resource itself.

- id:

  To delete, the id of the resource when `resource` is only the type.

## Value

`fhir_create()` and `fhir_update()` return the resource as stored by the
server (with its id and `meta.versionId`); for a `transaction` or
`batch` Bundle, the response Bundle of the server. `fhir_delete()`
returns `TRUE` invisibly.

## Examples

``` r
if (FALSE) { # interactive() && fhir_available("http://localhost:8080/fhir")
# With a local HAPI server
con <- fhir_connect("http://localhost:8080/fhir")
patient <- fhir_create(con, list(
  resourceType = "Patient",
  name = list(list(family = "Paredes Cevallos", given = list("Ana"))),
  gender = "female", birthDate = "1985-03-12"
))
patient$id

patient$telecom <- list(list(system = "phone", value = "0991234567"))
patient <- fhir_update(con, patient)
patient$meta$versionId

fhir_delete(con, patient)
}
```
