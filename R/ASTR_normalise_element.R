#' Normalise data against a single element
#'
#' Normalises values in all numeric columns in a data frame by dividing them by
#' the values of a reference element column, expressing each element as a ratio
#' relative to the reference element.
#'
#' For [ASTR objects][ASTR], only the concentration columns are normalised and
#' `reference` must be one of them. Mass fractions (e.g. wt% and ppm) are
#' converted into a common unit before division, so that their ratios are
#' unitless. Ratios involving other units keep the combined unit, e.g. a column
#' in at% divided by one in wt%. Columns in at% cannot be converted one by one
#' because the conversion depends on the whole composition of a sample. To
#' compare such columns, convert the composition with [at_to_wt()] or
#' [wt_to_at()] first.
#'
#' For all other data frames, all numeric columns are normalised and the user
#' must ensure that they share the same unit.
#'
#' @param df A data frame in wide format.
#' @param reference Character string with the column name of the element to
#'   normalise against. Must be a numeric column in `df`.
#'
#' @return The input data frame with normalised values. The reference element
#'   column is not divided by itself.
#'
#' @family data normalisation functions
#' @export
#'
#' @examples
#' df <- data.frame(
#'   ID = c("A", "B"),
#'   La = c(10, 5),
#'   Ce = c(20, 8),
#'   Nd = c(15, 6)
#' )
#' normalise_element(df, reference = "La")
#'
normalise_element <- function(df, reference = colnames(df)) {

  reference <- match.arg(reference)

  checkmate::assert_data_frame(df)

  cols <- normalisation_columns(df)

  if (!reference %in% cols) {
    stop(
      "Column '", reference, "' cannot be used for normalisation. ",
      "It must be a numeric column (a concentration column for ASTR objects)."
    )
  }

  values <- if (inherits(df, "ASTR")) unify_concentration_unit(df, "wtP") else df

  cols <- setdiff(cols, reference)
  df[cols] <- purrr::map(values[cols], function(x) x / values[[reference]])
  df
}
