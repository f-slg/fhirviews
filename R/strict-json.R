# Strict JSON input is opt-in. The generic parser retains its compatibility
# contract; this is a bounded JSON boundary, not a FHIR base/profile validator.
strict_json_stop <- function(reason, input_index = NA_integer_) {
  rlang::abort(paste0("Strict JSON input rejected: ", reason, "."),
    class = c("fhirviews_error_json_strict", "fhirviews_error"),
    reason = reason, input_index = input_index, call = NULL)
}
strict_json_limit <- function(x, maximum) {
  is.numeric(x) && length(x) == 1L && !is.na(x) && is.finite(x) &&
    x >= 1 && x == floor(x) && x <= maximum
}
strict_json_bytes <- function(bytes, index) {
  if (any(bytes == as.raw(0L))) strict_json_stop("raw_nul", index)
  text <- rawToChar(bytes)
  Encoding(text) <- "UTF-8"
  if (!validUTF8(text)) strict_json_stop("invalid_utf8", index)
  quitar_bom(text)
}
strict_json_file <- function(path, limit, index) {
  if (grepl("^[A-Za-z][A-Za-z0-9+.-]*://", path) ||
      !grepl("\\.(json|ndjson)(\\.gz)?$", path, ignore.case = TRUE) ||
      !file.exists(path) || dir.exists(path)) strict_json_stop("local_file_required", index)
  bytes <- tryCatch(withCallingHandlers({
    con <- if (grepl("\\.gz$", path, ignore.case = TRUE)) {
      gzfile(path, "rb")
    } else file(path, "rb")
    on.exit(close(con), add = TRUE)
    chunks <- list()
    total <- 0
    repeat {
      # Bound decompressed bytes, including a single extra byte to detect
      # truncation at the cap; no unbounded readLines or gz decompression.
      next_bytes <- readBin(con, "raw", n = as.integer(min(65536, limit - total + 1)))
      if (!length(next_bytes)) break
      total <- total + length(next_bytes)
      if (total > limit) strict_json_stop("byte_limit", index)
      if (any(next_bytes == as.raw(0L))) strict_json_stop("raw_nul", index)
      chunks[[length(chunks) + 1L]] <- next_bytes
    }
    if (length(chunks)) do.call(c, chunks) else raw()
  }, warning = function(w) strict_json_stop("input_read_warning", index)),
  error = function(e) {
    if (inherits(e, "fhirviews_error_json_strict")) stop(e)
    strict_json_stop("input_read_error", index)
  })
  bytes
}
# Reject escapes that cannot round-trip through R strings. A pair of
# backslashes denotes one literal backslash, so mask it before checking.
strict_json_escapes <- function(text, index) {
  if (!grepl("\\u", text, fixed = TRUE, useBytes = TRUE)) return(invisible(NULL))
  text <- gsub("\\\\", " ", text, fixed = TRUE, useBytes = TRUE)
  if (grepl("\\u0000", text, fixed = TRUE, useBytes = TRUE))
    strict_json_stop("escaped_nul", index)
  # A high UTF-16 surrogate must be immediately followed by a low one.
  # jsonlite can replace a lone high surrogate or combine it with another
  # escape, changing the value or even the name of a JSON member.
  text <- gsub("\\\\u[Dd][89ABab][[:xdigit:]]{2}\\\\u[Dd][C-Fc-f][[:xdigit:]]{2}",
               " ", text, perl = TRUE, useBytes = TRUE)
  if (grepl("\\\\u[Dd][89A-Fa-f][[:xdigit:]]{2}", text, perl = TRUE, useBytes = TRUE))
    strict_json_stop("unpaired_surrogate", index)
}
strict_json_unique <- function(x, depth, maximum, index) {
  if (!is.list(x)) return(invisible(NULL))
  if (depth > maximum) strict_json_stop("depth_limit", index)
  nm <- names(x)
  if (!is.null(nm) && anyDuplicated(nm))
    strict_json_stop("duplicate_member", index)
  for (child in x) {
    if (is.list(child)) strict_json_unique(child, depth + 1L, maximum, index)
  }
  invisible(NULL)
}
strict_json_parse <- function(text, index) {
  # jsonlite::validate checks the whole literal document. Never fromJSON,
  # which can interpret a URL or filename. Parser warnings fail closed.
  tryCatch(withCallingHandlers({
    if (!isTRUE(jsonlite::validate(text))) return(list(ok = FALSE))
    list(ok = TRUE, value = jsonlite::parse_json(text, simplifyVector = FALSE))
  }, warning = function(w) strict_json_stop("parser_warning", index)),
  error = function(e) {
    if (inherits(e, "fhirviews_error_json_strict")) stop(e)
    list(ok = FALSE)
  })
}
strict_json_resource_shape <- function(x, index) {
  if (!is.list(x) || is.null(names(x)) ||
      !is.character(x[["resourceType", exact = TRUE]]) ||
      length(x[["resourceType", exact = TRUE]]) != 1L ||
      is.na(x[["resourceType", exact = TRUE]]) ||
      !nzchar(x[["resourceType", exact = TRUE]]))
    strict_json_stop("resource_object_required", index)
  # Generic Bundle extraction has no schema contract. Refuse nonobject entry
  # resources before the existing extractor can interpret them downstream.
  if (identical(x[["resourceType", exact = TRUE]], "Bundle") &&
      !is.null(x[["entry", exact = TRUE]])) {
    entries <- x[["entry", exact = TRUE]]
    if (!is.list(entries) || !is.null(names(entries)))
      strict_json_stop("resource_object_required", index)
    for (entry in entries) {
      if (!is.list(entry) || is.null(names(entry)))
        strict_json_stop("resource_object_required", index)
      if (!is.null(entry[["resource", exact = TRUE]]))
        strict_json_resource_shape(entry[["resource", exact = TRUE]], index)
    }
  }
  invisible(NULL)
}
strict_json_check <- function(parsed, index, maximum) {
  strict_json_unique(parsed, 1L, maximum, index)
  if (is.list(parsed) && is.null(names(parsed))) {
    for (item in parsed) strict_json_resource_shape(item, index)
  } else strict_json_resource_shape(parsed, index)
  invisible(NULL)
}
strict_json_doc <- function(text, parsed, index, maximum) {
  strict_json_check(parsed, index, maximum)
  list(resources = recursos_desde_lista(parsed), source = text,
       aligned = es_recurso_suelto(parsed))
}
strict_json_parts <- function(text, index, maximum) {
  if (!nzchar(trimws(text))) return(list())
  strict_json_escapes(text, index)
  parsed <- strict_json_parse(text, index)
  if (isTRUE(parsed$ok)) return(list(strict_json_doc(text, parsed$value, index, maximum)))
  # NDJSON is explicit JSON objects (or resource arrays for compatibility
  # with the generic parser) per nonblank physical line, never filenames.
  lines <- strsplit(text, "\\r?\\n")[[1L]]
  lines <- lines[nzchar(trimws(lines))]
  if (length(lines) <= 1L) strict_json_stop("invalid_json", index)
  lapply(lines, function(line) {
    parsed <- strict_json_parse(line, index)
    if (!isTRUE(parsed$ok)) strict_json_stop("invalid_json", index)
    strict_json_doc(line, parsed$value, index, maximum)
  })
}

# V8 has already parsed each physical line separately. Inspect a limited
# group at a time in jsonlite, which retains all keys (even equal duplicates).
# Do not reserialize the parsed values: V8 evaluates the original decimals.
strict_json_batch <- function(lines) {
  for (start in seq.int(1L, length(lines), by = 512L)) {
    group <- lines[seq.int(start, min(start + 511L, length(lines)))]
    text <- paste0("[", paste(group, collapse = ","), "]")
    strict_json_escapes(text, NA_integer_)
    objects <- jsonlite::parse_json(text, simplifyVector = FALSE)
    if (length(objects) != length(group)) strict_json_stop("invalid_json")
    for (obj in objects) strict_json_check(obj, NA_integer_, 128L)
  }
}

#' Read FHIR JSON with an explicit bounded input policy
#'
#' A separate opt-in reader. [fhir_resources()] keeps its existing behavior.
#' Rejects raw NUL bytes, escaped U+0000, unpaired UTF-16 surrogate escapes,
#' malformed JSON, invalid UTF-8, duplicate member names (including nested
#' and escaped names) and non-resource-shaped inputs. File mode reads local
#' JSON/NDJSON files, optionally gzip-compressed, within a decompressed byte
#' budget. Does not validate FHIR versions, resource fields, profiles or codes.
#'
#' @param x UTF-8 character input, raw UTF-8 bytes, or explicit local file paths.
#' @param source Literal JSON/NDJSON text or explicit local `file` paths.
#' @param max_bytes Aggregate input byte limit (default 16 MiB; maximum 64 MiB).
#' @param max_depth Maximum inspected nesting depth (default 64; maximum 128).
#' @return A `fhir_recursos` object, with original source text for unchanged
#'   direct resource objects and NDJSON lines. Errors inherit
#'   `fhirviews_error_json_strict` and contain a reason and input index, not
#'   raw resource data or file paths.
#' @details This policy follows the unique member names and UTF-8
#'   requirements of FHIR JSON. A present nonempty resourceType string is a
#'   shape check only, not an inventory check; another FHIR release is not
#'   globally rejected. Simple wire text retains decimal lexemes; parsed R
#'   numerics and analytics may use binary64. No claim of arbitrary-precision
#'   numeric values, byte-identical Bundle flattening, or a complete security
#'   boundary is made. The depth check is after bounded JSON parsing; byte
#'   limits constrain delivered bytes, not total memory or CPU.
#' @export
#' @examples
#' fhir_resources_strict('{"resourceType":"Patient","id":"synthetic"}')
fhir_resources_strict <- function(x, source = c("text", "file"),
                                  max_bytes = 16777216L, max_depth = 64L) {
  source <- match.arg(source)
  if (!strict_json_limit(max_bytes, 64 * 1024^2) ||
      !strict_json_limit(max_depth, 128L)) strict_json_stop("invalid_limit")
  if (source == "file" &&
      (!is.character(x) || anyNA(x) || any(!nzchar(x))))
    strict_json_stop("local_file_required")
  if (source == "text" && !is.raw(x) &&
      (!is.character(x) || anyNA(x) || any(Encoding(x) == "bytes")))
    strict_json_stop("utf8_text_or_raw_required")
  inputs <- if (is.raw(x)) list(x) else as.list(x)
  total <- 0
  parts <- vector("list", length(inputs))
  for (i in seq_along(inputs)) {
    value <- inputs[[i]]
    if (source == "file") {
      bytes <- strict_json_file(value, max_bytes - total, i)
    } else if (is.raw(value)) {
      bytes <- value
    } else {
      value <- enc2utf8(value)
      if (!validUTF8(value)) strict_json_stop("invalid_utf8", i)
      if (nchar(value, type = "bytes") > max_bytes - total)
        strict_json_stop("byte_limit", i)
      bytes <- charToRaw(value)
    }
    total <- total + length(bytes)
    if (total > max_bytes) strict_json_stop("byte_limit", i)
    text <- strict_json_bytes(bytes, i)
    parts[[i]] <- strict_json_parts(text, i, max_depth)
  }
  strict_json_resources(parts)
}

strict_json_resources <- function(parts) {
  parts <- unlist(parts, recursive = FALSE, use.names = FALSE)
  if (!length(parts)) return(nuevo_fhir_recursos(list(), fuente = character(), alineada = TRUE))
  nuevo_fhir_recursos(unlist(lapply(parts, function(x) x$resources), recursive = FALSE),
    fuente = unname(vapply(parts, function(x) x$source, "")),
    alineada = all(vapply(parts, function(x) x$aligned, logical(1))))
}

#' @rdname fhir_resources_strict
#' @param origen Same as \code{source}: explicit "text" or "file".
#' @export
fhir_recursos_estrictos <- function(x, origen = c("text", "file"),
                                    max_bytes = 16777216L, max_depth = 64L) {
  fhir_resources_strict(x, source = origen, max_bytes = max_bytes,
                        max_depth = max_depth)
}
