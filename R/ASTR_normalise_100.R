#' Normalise data to 100%
#'
#' Rescales the values of each row so that they sum up to 100. This is commonly
#' used in compositional data analysis to express concentrations as relative
#' proportions.
#'
#' For [ASTR objects][ASTR], only the concentration columns are normalised.
#' Mass fractions (e.g. ppm or mg/kg) are converted to wt% before
#' normalisation and the results are returned in wt%. An error is thrown if any
#' concentration column is in another unit, because the sum would not be
#' meaningful:
#' * Columns in at% cannot be converted one by one because the conversion
#'   depends on the whole composition of a sample. Convert the composition with
#'   [at_to_wt()] first.
#' * Concentrations per volume (e.g. µg/ml) cannot be converted to wt% and must
#'   be removed from the data.
#'
#' For all other data frames, all numeric columns are normalised. Make sure that
#' `df` only contains numeric columns that should be part of the sum (e.g.
#' concentrations, but not coordinates or isotope ratios) and that they share
#' the same unit.
#'
#' @param df A data frame in wide format.
#'
#' @return The input data frame with normalised values.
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
#' normalise_100(df)
#'
normalise_100 <- function(df) {

  checkmate::assert_data_frame(df)

  cols <- normalisation_columns(df)

  if (inherits(df, "ASTR")) {
    df_unified <- unify_concentration_unit(df, "wtP")

    col_units <- purrr::map_chr(df_unified[cols], function(x) as.character(units(x)))
    not_wt <- col_units != "wtP"
    if (any(not_wt)) {
      stop(
        "The following concentration columns are not in a unit that can be ",
        "converted to wt% and cannot be normalised to 100%: ",
        paste0(names(col_units)[not_wt], " [", col_units[not_wt], "]", collapse = ", "),
        ". ", unit_conversion_hint()
      )
    }

    values <- normalise_rows(units::drop_units(as.data.frame(df_unified[cols])))
    df[cols] <- purrr::map(values, units::set_units, value = "wtP", mode = "standard")
    return(preserve_ASTR_attrs(df, df_unified))
  }

  df[cols] <- normalise_rows(df[cols])
  df
}
