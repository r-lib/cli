#' About cli pluralization
#'
#' @name pluralization
#' @family pluralization
#' @includeRmd man/chunks/pluralization.Rmd
NULL

make_quantity <- function(object) {
  val <- if (is.numeric(object)) {
    stopifnot(length(object) == 1)

    if (is.finite(object) && abs(object) <= .Machine$integer.max)
      as.integer(object)
    else
      object
  } else {
    length(object)
  }
}

#' Pluralization helper functions
#'
#' @rdname pluralization-helpers
#' @param expr For `no()` it is an expression that is printed as "no" in
#'   cli expressions, it is interpreted as a zero quantity. For `qty()`
#'   an expression that sets the pluralization quantity without printing
#'   anything. See examples below.
#'
#' @examples
#' nfile <- 0; cli_text("Found {no(nfile)} file{?s}.")
#'
#' #> Found no files.
#'
#' nfile <- 1; cli_text("Found {no(nfile)} file{?s}.")
#'
#' #> Found 1 file.
#'
#' nfile <- 2; cli_text("Found {no(nfile)} file{?s}.")
#'
#' #> Found 2 files.
#'
#' @export
#' @family pluralization

no <- function(expr) {
  stopifnot(is.numeric(expr), length(expr) == 1, !is.na(expr))
  structure(
    expr,
    class = "cli_no"
  )
}

#' @export

as.character.cli_no <- function(x, ...) {
  if (make_quantity(x) == 0) "no" else as.character(unclass(x))
}

#' @rdname pluralization-helpers
#' @export

qty <- function(expr) {
  structure(
    make_quantity(expr),
    class = "cli_noprint"
  )
}

#' @export

as.character.cli_noprint <- function(x, ...) {
  ""
}

parse_plural <- function(code, values) {
  # If we have the quantity already, then process it now.
  # Otherwise we put in a marker for it, and request post-processing.
  qty <- make_quantity(values$qty)
  if (!is.na(qty)) {
    process_plural(qty, code)
  } else {
    values$postprocess <- TRUE
    id <- random_id()
    values$pmarkers[[id]] <- code
    id
  }
}

stop_pluralization <- function(..., call. = sys.call(-1)) {
  cnd <- simpleError(.makeMessage(...), call = call.)
  class(cnd) <- c("cli_pluralization_error", "cli_error", class(cnd))
  stop(cnd)
}

process_plural <- function(qty, code) {
  parts <- strsplit(str_tail(code), "/", fixed = TRUE)[[1]]
  if (last_character(code) == "/") {
    parts <- c(parts, "")
  }
  if (length(parts) == 1) {
    if (is.finite(qty) & qty == 1) "" else parts[1]
  } else if (length(parts) == 2) {
    if (is.finite(qty) & qty == 1) parts[1] else parts[2]
  } else if (length(parts) == 3) {
    if (is.finite(qty) & qty == 0) {
      parts[1]
    } else if (is.finite(qty) & qty == 1) {
      parts[2]
    } else {
      parts[3]
    }
  } else {
    stop_pluralization("Invalid pluralization directive: `", code, "`")
  }
}

# Glue parses `{...}` expressions as R code, so quote characters inside
# `{?}` pluralization directives (for example the apostrophe in the
# French `l{?'/es }objet`) make it fail with "Unterminated quote" before
# the transformer ever sees the directive. Replace quotes inside `{?}`
# directives with unique placeholders before calling glue, and restore
# them in the result (#761).

hide_plural_quotes <- function(text) {
  sq <- paste0(random_id(), "sq")
  dq <- paste0(random_id(), "dq")
  while (
    any(grepl(sq, text, fixed = TRUE) | grepl(dq, text, fixed = TRUE))
  ) {
    sq <- paste0(random_id(), "sq")
    dq <- paste0(random_id(), "dq")
  }
  text <- vapply(
    text,
    hide_plural_quotes_one,
    character(1),
    sq = sq,
    dq = dq,
    USE.NAMES = FALSE
  )
  list(text = text, sq = sq, dq = dq)
}

hide_plural_quotes_one <- function(text, sq, dq) {
  if (is.na(text)) {
    return(text)
  }
  m <- gregexpr("\\{\\?[^}]*\\}", text, perl = TRUE)[[1]]
  if (m[1] == -1) {
    return(text)
  }
  lens <- attr(m, "match.length")
  for (i in rev(seq_along(m))) {
    seg <- substr(text, m[i], m[i] + lens[i] - 1)
    seg <- gsub("'", sq, seg, fixed = TRUE)
    seg <- gsub('"', dq, seg, fixed = TRUE)
    text <- paste0(
      substr(text, 1, m[i] - 1),
      seg,
      substr(text, m[i] + lens[i], nchar(text))
    )
  }
  text
}

hide_plural_quotes_in_dots <- function(dots) {
  is_chr <- vapply(dots, is.character, logical(1))
  all_text <- unlist(dots[is_chr], use.names = FALSE)
  hidden <- hide_plural_quotes(all_text)
  if (any(is_chr)) {
    pos <- 1L
    for (i in which(is_chr)) {
      len <- length(dots[[i]])
      if (len > 0) {
        dots[[i]] <- hidden$text[pos:(pos + len - 1)]
        pos <- pos + len
      }
    }
  }
  hidden$dots <- dots
  hidden
}

restore_plural_quotes <- function(text, sq, dq) {
  text[] <- gsub(sq, "'", text, fixed = TRUE)
  text[] <- gsub(dq, '"', text, fixed = TRUE)
  text
}

post_process_plurals <- function(str, values) {
  if (!values$postprocess) {
    return(str)
  }
  if (values$num_subst == 0) {
    stop_pluralization("Cannot pluralize without a quantity")
  }
  if (values$num_subst != 1) {
    stop_pluralization("Multiple quantities for pluralization")
  }

  qty <- make_quantity(values$qty)
  for (i in seq_along(values$pmarkers)) {
    mark <- values$pmarkers[i]
    str <- sub(names(mark), process_plural(qty, mark[[1]]), str)
  }

  str
}

#' String templating with pluralization
#'
#' `pluralize()` is similar to [glue::glue()], with two differences:
#' * It supports cli's [pluralization] syntax, using `{?}` markers.
#' * It collapses substituted vectors into a comma separated string.
#'
#' See [pluralization] and some examples below.
#'
#' You need to install the glue package to use this function.
#'
#' @param ...,.envir,.transformer All arguments are passed to [glue::glue()].
#'
#' @export
#' @family pluralization
#' @examplesIf requireNamespace("glue", quietly = TRUE)
#' # Regular plurals
#' nfile <- 0; pluralize("Found {nfile} file{?s}.")
#' nfile <- 1; pluralize("Found {nfile} file{?s}.")
#' nfile <- 2; pluralize("Found {nfile} file{?s}.")
#'
#' # Irregular plurals
#' ndir <- 1; pluralize("Found {ndir} director{?y/ies}.")
#' ndir <- 5; pluralize("Found {ndir} director{?y/ies}.")
#'
#' # Use 'no' instead of zero
#' nfile <- 0; pluralize("Found {no(nfile)} file{?s}.")
#' nfile <- 1; pluralize("Found {no(nfile)} file{?s}.")
#' nfile <- 2; pluralize("Found {no(nfile)} file{?s}.")
#'
#' # Use the length of character vectors
#' pkgs <- "pkg1"
#' pluralize("Will remove the {pkgs} package{?s}.")
#' pkgs <- c("pkg1", "pkg2", "pkg3")
#' pluralize("Will remove the {pkgs} package{?s}.")
#'
#' pkgs <- character()
#' pluralize("Will remove {?no/the/the} {pkgs} package{?s}.")
#' pkgs <- c("pkg1", "pkg2", "pkg3")
#' pluralize("Will remove {?no/the/the} {pkgs} package{?s}.")
#'
#' # Multiple quantities
#' nfiles <- 3; ndirs <- 1
#' pluralize("Found {nfiles} file{?s} and {ndirs} director{?y/ies}")
#'
#' # Explicit quantities
#' nupd <- 3; ntotal <- 10
#' cli_text("{nupd}/{ntotal} {qty(nupd)} file{?s} {?needs/need} updates")

pluralize <- function(
  ...,
  .envir = parent.frame(),
  .transformer = glue::identity_transformer
) {
  values <- new.env(parent = emptyenv())
  values$empty <- random_id()
  values$qty <- values$empty
  values$num_subst <- 0L
  values$postprocess <- FALSE
  values$pmarkers <- list()

  tf <- function(text, envir) {
    if (substr(text, 1, 1) == "?") {
      if (identical(values$qty, values$empty)) {
        values$postprocess <- TRUE
        id <- random_id()
        values$pmarkers[[id]] <- text
        return(id)
      } else {
        return(process_plural(make_quantity(values$qty), text))
      }
    } else {
      values$num_subst <- values$num_subst + 1
      qty <- .transformer(text, envir)
      values$qty <- qty
      return(inline_collapse(qty))
    }
  }

  hidden <- hide_plural_quotes_in_dots(list(...))
  raw <- do.call(
    glue::glue,
    c(hidden$dots, list(.envir = .envir, .transformer = tf, .comment = ""))
  )
  out <- post_process_plurals(raw, values)
  restore_plural_quotes(out, hidden$sq, hidden$dq)
}
