test_spider_df <- data.frame(
  Sample = c("A", "B", "C", "D"),
  La = c(10, 5, NA, NA),
  Ce = c(20, NA, NA, NA),
  Nd = c(15, 6, 12, NA)
)

p <- ggplot(test_spider_df) +
  geom_spider(aes(elements = c("La", "Ce", "Nd"), colour = Sample))

p_ref <- ggplot(test_spider_df) +
  geom_spider(
    aes(elements = c("La", "Ce", "Nd"), colour = Sample),
    reference = "chondrite"
  )

p_log <- p_ref + scale_y_log10()

# Visual tests

test_that("geom_spider builds", {
  expect_s3_class(p, "ggplot")
  expect_s3_class(p$layers[[1]]$geom, "GeomSpider")
  expect_equal(rlang::as_name(p$layers[[1]]$mapping$group), "spider_group")
  skip_if_not_installed("vdiffr")
  vdiffr::expect_doppelganger("spider", p)
  vdiffr::expect_doppelganger("spider_chondrite", p_ref)
  vdiffr::expect_doppelganger("spider_chondrite_log", p_log)
})

test_that("geom_spider handles ASTR objects with units", {
  test_astr <- as_ASTR(
    data.frame(
      ID = c("a", "b"),
      "La_ppm" = c(10, 5),
      "Ce_ppm" = c(20, 10),
      "Nd_ppm" = c(15, 6),
      "Sm_wt%" = c(0.0005, 0.0003),
      check.names = FALSE
    )
  )

  # same unit: plotted without units
  built <- ggplot_build(
    ggplot(test_astr) + geom_spider(aes(elements = c("La", "Ce", "Nd")))
  )
  expect_equal(built$data[[1]]$y, c(10, 20, 15, 5, 10, 6))

  # different units: informative error, no implicit conversion
  expect_error(
    ggplot_build(
      ggplot(test_astr) + geom_spider(aes(elements = c("La", "Ce", "Sm")))
    ),
    "same unit.*Sm \\[wtP\\]"
  )

  # normalised values are unitless, so different units are fine
  built_ref <- ggplot_build(
    ggplot(test_astr) +
      geom_spider(aes(elements = c("La", "Ce", "Sm")), reference = "chondrite")
  )
  expect_equal(
    built_ref$data[[1]]$y[3],
    0.0005 * 1e4 / as.numeric(references_geochem$chondrite["Sm"])
  )
})
