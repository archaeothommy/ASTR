# Shared data
df <- data.frame(
  ID = c("A", "B", "C", "D"),
  La = c(10, NA, 5, 20),
  Ce = c(20, 8, NA, 40),
  Nd = c(15, 6, 3, 30),
  X = c(1, 2, 3, 4)
)

# small ASTR object with concentrations in convertible units
test_astr <- as_ASTR(
  data.frame(
    ID = c("a", "b"),
    site = c("x", "y"),
    "Cu_wt%" = c(90, 80),
    "Sn_wt%" = c(8, 15),
    "Pb_ppm" = c(20000, 50000),
    "206Pb/204Pb" = c(18.5, 18.7),
    check.names = FALSE
  ),
  context = "site"
)

suppressWarnings(
  test_input <- read_ASTR(
    system.file("extdata", "test_data_input_good.csv", package = "ASTR"),
    id_column = "Sample",
    context = 1:7
  )
)

# normalise_geochem

test_that("normalise_geochem handles all cases", {

  # Run normalisation using internal reference data
  result <- normalise_geochem(df, reference = "chondrite")

  # Check normalization math (using real reference values)
  expect_equal(result$La_chondrite, df$La / as.numeric(references_geochem$chondrite["La"]))
  expect_equal(result$Ce_chondrite, df$Ce / as.numeric(references_geochem$chondrite["Ce"]))
  expect_equal(result$Nd_chondrite, df$Nd / as.numeric(references_geochem$chondrite["Nd"]))

  # Check non-element columns unchanged
  expect_equal(result$X, df$X)
  expect_equal(result$ID, df$ID)

  # Check NA values preserved
  expect_true(is.na(result$La[2]))
  expect_true(is.na(result$Ce[3]))

  # Error when no matching elements
  df_none <- data.frame(ID = c("A", "B"), X = c(1, 2))
  expect_error(
    normalise_geochem(df_none, reference = "chondrite"),
    regexp = "does not include any element"
  )

  # Structure checks
  expect_s3_class(result, "data.frame")
  expect_equal(nrow(result), nrow(df))
  expect_equal(names(result), c(names(df), "La_chondrite", "Ce_chondrite", "Nd_chondrite"))
})

test_that("ASTR objects handled as intended", {

  # Sn is given in µg/ml, which cannot be converted into mg/kg
  expect_error(
    normalise_geochem(test_input, "chondrite"),
    "cannot be converted.*Sn \\[µg/ml\\]"
  )

  test_input_mass <- dplyr::select(test_input, -"Sn")
  normalised <- normalise_geochem(test_input_mass, "chondrite")

  expect_true("ASTR" %in% class(normalised))
  expect_equal(get_contextual_columns(normalised[1:8]), get_contextual_columns(test_input_mass))
  expect_equal(
    attributes(normalised[["Sb_chondrite"]]),
    attributes(test_input[["Sample"]])
  )

  # values with units are converted before normalisation (mg/kg / mg/kg)
  expect_equal(
    as.numeric(normalised[["Sb_chondrite"]]),
    as.numeric(test_input[["Sb"]]) /
      as.numeric(references_geochem$chondrite["Sb"])
  )

  # wt% are converted into mg/kg before normalisation
  expect_equal(
    as.numeric(normalised[["Pb_chondrite"]]),
    as.numeric(test_input[["Pb"]]) * 1e4 /
      as.numeric(references_geochem$chondrite["Pb"])
  )

})


test_that("reference compositions use correct element symbols", {
  for (ref in references_geochem) {
    expect_true(all(names(ref) %in% elements_data))
  }
})

# normalise_100

test_that("normalise_100 works", {
  result <- normalise_100(df)
  numeric_cols <- names(df)[purrr::map_lgl(df, is.numeric)]
  expect_equal(rowSums(result[numeric_cols], na.rm = TRUE), rep(100, nrow(df)), tolerance = 1e-10)
  expect_equal(result$ID, df$ID)
  expect_error(normalise_100(list()))
})

test_that("normalise_100 handles ASTR objects", {
  result <- normalise_100(test_astr)
  expect_s3_class(result, "ASTR")
  expect_equal(units::deparse_unit(result$Pb), "wtP")
  # ppm are converted to wt% before normalisation
  expect_equal(as.numeric(result$Pb), c(2, 5))
  expect_equal(
    rowSums(units::drop_units(as.data.frame(result[c("Cu", "Sn", "Pb")]))),
    c(100, 100),
    ignore_attr = TRUE
  )
  # non-concentration columns are not changed
  expect_equal(result$`206Pb/204Pb`, test_astr$`206Pb/204Pb`)
  expect_equal(attr(result$Cu, "ASTR_class"), attr(test_astr$Cu, "ASTR_class"))
  # at% and concentrations per volume cannot be summed with wt%
  expect_error(normalise_100(test_input), "S \\[atP\\].*Sn \\[.*at_to_wt")
})

# normalise_element

test_that("normalise_element works", {
  result <- normalise_element(df, reference = "La")
  expect_equal(result$Ce, df$Ce / df$La)
  expect_equal(result$Nd, df$Nd / df$La)
  expect_error(normalise_element(df, reference = "ID"))
  expect_error(normalise_element(df, reference = "Sm"))
})

test_that("normalise_element handles ASTR objects", {
  result <- normalise_element(test_astr, reference = "Cu")
  # wt% and ppm are converted into each other before division
  expect_equal(as.numeric(result$Pb), c(2 / 90, 5 / 80))
  expect_equal(units::deparse_unit(result$Pb), "1")
  expect_equal(result$Cu, test_astr$Cu)
  expect_equal(result$`206Pb/204Pb`, test_astr$`206Pb/204Pb`)
  expect_error(normalise_element(test_astr, reference = "206Pb/204Pb"))
})

# normalise_sample

test_that("normalise_sample works", {
  result <- normalise_sample(df, reference = "A", id_column = "ID")
  ref_row <- df[df$ID == "A", ]
  expect_equal(result$La, df$La / ref_row$La)
  expect_equal(result$Ce, df$Ce / ref_row$Ce)
  expect_error(normalise_sample(df, reference = "Z", id_column = "ID"))

  df_dup <- rbind(df, df[1, ])
  expect_error(normalise_sample(df_dup, reference = "A", id_column = "ID"))
  expect_error(normalise_sample(df, reference = "A", id_column = "nonexistent"))
})

test_that("normalise_sample handles ASTR objects", {
  result <- normalise_sample(test_astr, reference = "a")
  expect_equal(as.numeric(result$Pb), c(1, 2.5))
  expect_equal(units::deparse_unit(result$Pb), "1")
  expect_equal(result$`206Pb/204Pb`, test_astr$`206Pb/204Pb`)
})

# normalise_data wrapper

test_that("normalise_data dispatches correctly", {
  expect_equal(
    normalise_data(df, type = "geochem", reference = "chondrite"),
    normalise_geochem(df, "chondrite")
  )
  expect_equal(
    normalise_data(df, type = "hundred"),
    normalise_100(df)
  )
  expect_equal(
    normalise_data(df, type = "element", reference = "La"),
    normalise_element(df, "La")
  )
  expect_equal(
    normalise_data(df, type = "sample", reference = "A", id_column = "ID"),
    normalise_sample(df, "A", id_column = "ID")
  )

  # errors
  expect_error(normalise_data(df, type = "wrong"))
  expect_error(normalise_data(list(), type = "hundred"))
  expect_error(normalise_data(df, reference = "chondrite"), "must be NULL")
  expect_error(normalise_data(df, type = "geochem"), "must be provided")
  expect_error(normalise_data(df, type = "sample"), "must be provided")
})
