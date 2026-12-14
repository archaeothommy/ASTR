#' Normalise data against a sample
#'
#' Normalises all numeric columns in a data frame by dividing them by the
#' respective values of a reference sample.
#'
#' For [ASTR objects][ASTR], only the concentration columns are normalised. The
#' normalised values are unitless.
#'
#' @param df A data frame in wide format.
#' @param reference Character string with the ID value of the sample to
#'   normalise against.
#' @param id_column String with the column name of the sample IDs in `df`.
#'   Default is `"ID"`.
#'
#' @return The input data frame with normalised values.
#'
#' @family data normalisation functions
#' @export
#'
#' @examples
#' df <- data.frame(
#'   ID = c("A", "B", "C"),
#'   La = c(10, 5, 8),
#'   Ce = c(20, 8, 15),
#'   Nd = c(15, 6, 12)
#' )
#' normalise_sample(df, reference = "A", id_column = "ID")
#'
normalise_sample <- function(df, reference, id_column = "ID") {

  checkmate::assert_data_frame(df)
  checkmate::assert_string(reference)
  checkmate::assert_choice(id_column, colnames(df))

  ref_row <- which(df[[id_column]] == reference)

  if (length(ref_row) == 0) {
    stop("ID '", reference, "' not found in column '", id_column, "'.")
  }

  # Check ID uniqueness
  if (length(ref_row) > 1) {
    stop("More than one row matches ID '", reference, "'. IDs must be unique.")
  }

  cols <- normalisation_columns(df)
  df[cols] <- purrr::map(df[cols], function(x) x / x[ref_row])
  df
}
