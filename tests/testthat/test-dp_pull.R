test_that("dp_pull errors with the git2r message when the pull fails", {
  withr::local_envvar(GITHUB_PAT = "dummy")
  local_mocked_bindings(is_valid_dp_repository = function(...) TRUE)
  # Braces in the message check that it is not interpolated by cli.
  local_mocked_bindings(
    pull = function(...) stop("could not reach {remote}"),
    .package = "git2r"
  )

  expect_error(
    dp_pull(project_path = withr::local_tempdir()),
    "could not reach {remote}",
    fixed = TRUE
  )
})

test_that("dp_pull returns TRUE when git2r pulls successfully", {
  withr::local_envvar(GITHUB_PAT = "dummy")
  local_mocked_bindings(is_valid_dp_repository = function(...) TRUE)
  local_mocked_bindings(pull = function(...) invisible(NULL), .package = "git2r")

  expect_true(dp_pull(project_path = withr::local_tempdir()))
})
