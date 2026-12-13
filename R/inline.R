if (getRversion() >= "2.15.1") {
  utils::globalVariables("app")
}

inline_generic <- function(app, x, style) {
  if (is.character(x) && any(grepl("\n", x))) {
    if (getOption("cli.warn_inline_newlines", FALSE)) {
      warning("cli replaced newlines within {. ... } with spaces")
    }
    x <- gsub_("\n", " ", x, useBytes = TRUE, fixed = TRUE)
  }

  before <- call_if_fun(style$before)
  after <- call_if_fun(style$after)
  transform <- style$transform
  if (is.function(transform)) {
    if (length(formals(transform)) == 1) {
      x <- transform(x)
    } else {
      x <- transform(x, app = app, style = style)
    }
  }
  collapse <- style$collapse
  if (is.character(collapse)) {
    x <- paste0(x, collapse = collapse[1])
  }
  if (is.function(collapse)) {
    x <- collapse(x)
  }
  xx <- paste0(before, x, after)
  fmt <- style$fmt
  if (!is.null(fmt) && is.function(fmt)) {
    if (length(formals(fmt)) == 1) {
      xx <- vcapply(xx, fmt)
    } else {
      xx <- vcapply(xx, fmt, app = app, style = style)
    }
  }
  prefix <- call_if_fun(style$prefix)
  postfix <- call_if_fun(style$postfix)

  paste0(prefix, xx, postfix)
}

inline_collapse <- function(x, style = list()) {
  last <- style[["vec-last"]] %||% style[["vec_last"]] %||% ", and "
  sep <- style[["vec-sep"]] %||% style[["vec_sep"]] %||% ", "
  sep2 <- style[["vec-sep2"]] %||% style[["vec_sep2"]] %||% sub("^,", "", last)

  trunc <- style[["vec-trunc"]] %||% style[["vec_trunc"]] %||% 20L
  col_style <- style[["vec-trunc-style"]] %||% "both-ends"

  ansi_collapse(
    x,
    sep = sep,
    sep2 = sep2,
    last = last,
    trunc = trunc,
    style = col_style
  )
}

#' This glue transformer performs the inline styling of cli
#'
#' The two rules are the following:
#' * If `code` is a class expression (i.e. it starts with a dot),
#'   then we open a `<span>` with the right class and recurse.
#' * If `code` is not a class expression (i.e. it does not start with a
#'   dor), then we collapse vectors.
#'
#' The rest of the work is about:
#' * Making sure that the outside container's non-inherited style is _not_
#'   applied to the substitution. E.g. in
#'   ```r
#'   cli_h2("This is heading number {n}")
#'   ```
#'   The `before` and `after`, etc. style attributes should not be applied
#'   to `{n}`.
#' * While making sure that the inline style's non-inherited style is
#'   applied to brace expressions. I.e. in
#'   ```r
#'   cli_text("{.fun {x}}")
#'   ```
#'   every element of `x` should be formatted as a function name.
#' * Adding extra classes from the `class-map` to the right `<span>`.
#' * Adding extra styles from [cli_vec()] to the right `<span>`.
#'
#' A class expression is a brace expression if it is of the form:
#' ```
#' {.class {expr}}
#' ```
#' I.e. `{expr}` must be a single glue substitution which is not a class
#' expression. These are treated differently internally, because they do
#' collapsing, and the styling must be applied before collapsing. For other
#' expressions the styling is applied after collapsing. E.g.
#' ```r
#' cli_text("{.fun {1:3}}")
#' #> `1()`, `2()`, and `3()`
#'
#' cli_text("{.fun f{1}}")
#' #> `f1()`
#' ```
#' In the first case `.fun` is applied to each element of `1:3`, whereas
#' in the second case, the `{1}` (rather trivial) substitution is performed
#' first, and then `.fun` is applied to `"f1"`.
#'
#' See the rest of the comments inline (pun intended).
#'
#' @param code The text inside the `{...}` glue substitution.
#' @param envir Environment with the data to perform the styling.
#'   The actual substituted values have the form `v<x>`, where `<x>` is
#'   a number. The rest of the values are metadata. E.g. the app itself is
#'   added as `envir$app`.
#' @return The substituted and styles text, a character scalar.
#'
#' @noRd

inline_transformer <- function(code, envir) {
  app <- envir$app

  match <- regexpr(inline_regex(), code, perl = TRUE)
  has_style <- match != -1

  if (has_style) {
    # styling
    starts <- attr(match, "capture.start")
    ends <- starts + attr(match, "capture.length") - 1L
    captures <- substring(code, starts, ends)
    funname <- captures[[1]]
    text <- captures[[2]]

    id <- clii__container_start(app, "span", class = funname)
    on.exit(clii__container_end(app, id), add = TRUE)

    # If we don't have a brace expression, then we add another class-less
    # `<span>` here, because this will be the one replaced by the pure
    # substitutions (the other branch of the `if`). This ensures that
    # (non-inherited) styling will _not_ be applied before collapsing them,
    # but only to the whole non-brace expression. We don't need to end this
    # container, because the one above (`id`) will end this one as well.

    braceexp <- grepl("^[<][^.][^}]*[>]$", text) &&
      count_brace_exp(text, .open = "<", .close = ">") == 1
    if (!braceexp) {
      id2 <- clii__container_start(app, "span", class = NULL)
    }

    out <- glue(
      text,
      .envir = envir,
      .transformer = inline_transformer,
      .open = paste0("<", envir$marker),
      .close = paste0(envir$marker, ">")
    )

    # If we don't have a brace expression, then (non-inherited) styling was
    # not applied internally, and we need to apply it now. We also need to
    # end the dummy class-less `<span>` here, so we use the original styled
    # contained (`id`).

    if (!braceexp) {
      clii__container_end(app, id2)
      style <- app$get_current_style()
      out <- inline_generic(app, out, style)
    }

    out
  } else {
    # plain substitution
    expr <- parse(text = code, keep.source = FALSE)
    val <- eval(expr, envir = envir)

    # If we are inside another `<span>`, then we'll "replace" that with a
    # new one, so we can add extra classes (from `class-map`) and styles
    # (from [cli_vec()] to it. Replacing means that we look up the right
    # classes and the id, end the container, and create another one with
    # the same classes (+ from `class_map`), the same id, and potentially
    # the styles from [cli_vec()].
    #
    # If we are not inside another `<span>`, then we'll just add a
    # class-less span, so that the non-inherited styles (e.g. `before`) are
    # not used before collapsing.

    # Is this substitution already nested inside a span with its own
    # `transform` (e.g. `.href`, `.run`, `.url` build hyperlinks)? Check
    # all open ancestors, not just the immediate one, because a
    # non-brace-expression like `.href [text]({expr})` wraps `expr` in
    # an extra class-less span first, see below.
    ancestor_transform <- any(vlapply(
      app$styles,
      function(s) !is.null(s[["transform"]])
    ))

    node <- utils::tail(app$doc, 1)[[1]]
    if (node$tag == "span") {
      class <- node$class
      id <- node$id
      clii__container_end(app, id = node$id)
    } else {
      class <- NULL
      id <- NULL
    }

    rcls <- class(val)
    stls <- app$get_current_style()$`class-map`
    cls <- na.omit(match(rcls, names(stls)))[1]
    if (!is.na(cls)) {
      new_class <- stls[[cls]]
      # A `class-map` entry (e.g. `fs_path -> "file"`) is meant to
      # auto-style bare values. If the value is already inside an
      # explicit span that has its own `transform`, and the mapped
      # class also has a `transform`, stacking both is undefined: the
      # mapped class's transform can corrupt the explicit span's output
      # (e.g. embedding ANSI/quoting into a hyperlink's URL). In that
      # case, keep the explicit class only and skip the mapped one.
      conflicts <- ancestor_transform &&
        !is.null(class_map_style(app, new_class)[["transform"]])
      if (!conflicts) {
        class <- c(class, new_class)
      }
    }

    vec_style <- attr(val, "cli_style")
    tid <- if (!is.null(vec_style)) {
      app$add_theme(list(span = vec_style))
    }

    id <- clii__container_start(
      app,
      "span",
      id = id,
      class = paste(class, collapse = " "),
      theme = tid
    )
    # We don't need to end the replacement container, that happens upstream.
    if (node$tag != "span") {
      on.exit(clii__container_end(app, id), add = TRUE)
    }

    style <- app$get_current_style()
    inline_collapse(
      inline_generic(app, val, style = style),
      style = style
    )
  }
}

# Resolve the style that a `<span class="{class}">` would get, as a
# child of the current document, without actually adding it to the
# document. Used to check whether a `class-map` class would introduce
# its own `transform`, see `inline_transformer()`.

class_map_style <- function(app, class) {
  doc <- c(app$doc, list(list(tag = "span", id = "", class = class)))
  sels <- list()
  for (t in seq_along(app$themes)) {
    theme <- app$themes[[t]]
    for (i in seq_len(nrow(theme))) {
      if (match_selector(theme$parsed[[i]], doc)) {
        sels <- utils::modifyList(sels, theme$style[[i]])
      }
    }
  }
  sels
}

clii__inline <- function(app, text, .list) {
  ## Inject that app, so we can style
  texts <- c(if (!is.null(text)) list(text), .list)
  out <- lapply(texts, function(t) {
    t$values$app <- app
    glue(
      t$str,
      .envir = t$values,
      .transformer = inline_transformer,
      .open = paste0("<", t$values$marker),
      .close = paste0(t$values$marker, ">"),
      .trim = FALSE
    )
  })
  paste(out, collapse = "")
}

inline_regex <- function() "(?s)^[.]([-[:alnum:]_]+)[[:space:]]+(.*)"

make_cmd_transformer <- function(values, .call = NULL, .eval = TRUE) {
  values$marker <- random_id()
  values$qty <- NA_integer_
  values$num_subst <- 0L
  values$postprocess <- FALSE
  values$pmarkers <- list()
  if (!.eval) {
    values$exprs <- expression()
  }

  # These are common because of purrr's default argument names, so we
  # hardcode them es exceptions. They are in packages
  # crossmap, crosstable, rstudio.prefs, rxode2, starter.
  # rxode2 has the other ones, and we should fix that in rxode2
  # the function calls are in the oolong packagee, need to fix this as well.
  exceptions <- c(
    ".x",
    ".y",
    ".",
    ".md",
    ".met",
    ".med",
    ".mul",
    ".muR",
    ".dir",
    ".muU",
    ".sym_flip(bool_word)",
    ".sym_flip(bool_topic)",
    ".sym_flip(bool_wsi)"
  )

  # it is not easy to do better than this, we would need to pass a call
  # down from the exported functions

  caller <- .call %||% sys.call(-1)
  function(code, envir) {
    first_char <- substr(code, 1, 1)

    # {?} pluralization
    if (first_char == "?") {
      parse_plural(code, values)

      # {.} cli style
    } else if (first_char == "." && !code %in% exceptions) {
      m <- regexpr(inline_regex(), code, perl = TRUE)
      has_match <- m != -1
      if (!has_match) {
        throw(cli_error(
          call. = caller,
          .class = c("cli_style_error", "cli_error"),
          "Invalid cli literal: {.code {{{abbrev(code, 10)}}}} starts with a dot.",
          "i" = "Interpreted literals must not start with a dot in cli >= 3.4.0.",
          "i" = paste(
            "{.code {{}}} expressions starting with a dot are",
            "now only used for cli styles."
          ),
          "i" = paste(
            "To avoid this error, put a space character after",
            "the starting {.code {'{'}} or use parentheses:",
            "{.code {{({abbrev(code, 10)})}}}."
          )
        ))
      }

      starts <- attr(m, "capture.start")
      ends <- starts + attr(m, "capture.length") - 1L
      captures <- substring(code, starts, ends)
      funname <- captures[[1]]
      text <- captures[[2]]

      out <- glue(
        text,
        .envir = envir,
        .transformer = sys.function(),
        .cli = TRUE
      )
      paste0("<", values$marker, ".", funname, " ", out, values$marker, ">")

      # {} plain substitution
    } else {
      expr <- parse(text = code, keep.source = FALSE) %??%
        cli_error(
          call. = caller,
          .class = c("cli_parse_error", "cli_error"),
          "Could not parse cli {.code {{}}} expression:
           {.code {abbrev(code, 20)}}."
        )
      if (.eval) {
        res <- eval(expr, envir = envir) %??%
          cli_error(
            call. = caller,
            "Could not evaluate cli {.code {{}}} expression:
             {.code {abbrev(code, 20)}}."
          )
      } else {
        values$exprs <- c(values$exprs, expr)
        res <- 1L
      }
      # Objects can have an `as.character()` method, so only plain
      # functions and environments are rejected
      if (
        !is.object(res) &&
          typeof(res) %in% c("closure", "builtin", "special", "environment")
      ) {
        throw(cli_error(
          call. = caller,
          .class = c("cli_glue_error", "cli_error"),
          "The cli expression {.code {{{abbrev(code, 20)}}}} must evaluate
           to a character-like value, not {.cls {class(res)[1]}}.",
          "i" = "Escape literal braces with {.code {'{{'}} and {.code {'}}'}}."
        ))
      }

      id <- paste0("v", length(values))
      values[[id]] <- res
      values$qty <- if (length(res) == 0) 0 else res
      values$num_subst <- values$num_subst + 1L
      paste0("<", values$marker, id, values$marker, ">")
    }
  }
}

glue_cmd <- function(
  ...,
  .envir,
  .call = sys.call(-1),
  .trim = TRUE,
  .eval = TRUE
) {
  str <- paste0(unlist(list(...), use.names = FALSE), collapse = "")
  values <- new.env(parent = emptyenv())
  transformer <- make_cmd_transformer(values, .call = .call, .eval = .eval)
  pstr <- glue(
    str,
    .envir = .envir,
    .transformer = transformer,
    .cli = TRUE,
    .trim = .trim
  )
  glue_delay(
    str = post_process_plurals(pstr, values),
    values = values
  )
}

#' Extract variable and function names from cli format strings
#'
#' Parses cli [inline markup][inline-markup] and glue substitutions in
#' `text` without evaluating the embedded R expressions, returning the
#' symbol names referenced inside `{...}` interpolation blocks via
#' [base::all.vars()].
#'
#' Static analysis tools (such as `lintr::object_usage_linter()`) can use
#' `cli_extract_vars()` to discover variables and functions referenced in
#' cli calls. Malformed cli strings or R expressions signal an error of
#' class `"cli_error"` (with subclasses `"cli_glue_error"`,
#' `"cli_style_error"`, `"cli_parse_error"`, and
#' `"cli_pluralization_error"`), so static analysis callers should wrap
#' `cli_extract_vars()` in [base::tryCatch()].
#'
#' If `text` is a named character vector (for example, as passed to
#' [cli_dl()], [cli_li()], [cli_bullets()], or [cli_abort()]), both
#' `names(text)` and `text` are inspected.
#'
#' @param text Character vector of cli format strings.
#' @param functions Logical scalar passed to [base::all.vars()]: whether to
#'   include function names in addition to variable names. Defaults to
#'   `TRUE`.
#' @param unique Logical scalar passed to [base::all.vars()]: whether to
#'   deduplicate extracted symbol names. Defaults to `TRUE`.
#' @return Character vector of extracted symbol names.
#'
#' @export
#' @examples
#' cli_extract_vars(
#'   "{.arg x} has {length(x)} elements, but it should be {.emph {length(y)}}"
#' )
#' cli_extract_vars(
#'   "{.arg x} has {length(x)} elements, but it should be {.emph {length(y)}}",
#'   functions = FALSE
#' )

cli_extract_vars <- function(text, functions = TRUE, unique = TRUE) {
  if (length(text) == 0L) {
    return(character())
  }
  text <- c(names(text), as.character(text))
  call <- sys.call()
  exprs <- lapply(text, function(x) {
    glue_cmd(x, .envir = emptyenv(), .call = call, .eval = FALSE)$values$exprs
  })
  all.vars(do.call(c, exprs), functions = functions, unique = unique)
}

glue_no_cmd <- function(...) {
  str <- paste0(unlist(list(...), use.names = FALSE), collapse = "")
  values <- new.env(parent = emptyenv())
  glue_delay(
    str = str,
    values = values
  )
}

glue_delay <- function(str, values = NULL) {
  structure(
    list(str = str, values = values),
    class = "cli_glue_delay"
  )
}
