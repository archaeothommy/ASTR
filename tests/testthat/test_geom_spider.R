test_spider_df <- data.frame(
  Sample = c("A", "B", "C", "D"),
  La = c(10, 5, NA, NA),
  Ce = c(20, NA, NA, NA),
  Nd = c(15, 6, 12, NA),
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
