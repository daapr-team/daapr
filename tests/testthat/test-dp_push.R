# Create a local git repo with one commit and an `origin` remote pointing at
# `remote_path` (which need not exist).
local_push_repo <- function(remote_path, env = parent.frame()) {
  repo_path <- withr::local_tempdir("dp_push_repo", .local_envir = env)
  repo <- git2r::init(repo_path, branch = "main")
  git2r::config(repo, user.name = "Example User", user.email = "user@example.com")
  writeLines("x", file.path(repo_path, "a.txt"))
  git2r::add(repo, file.path(repo_path, "a.txt"))
  git2r::commit(repo, message = "first")
  git2r::remote_add(repo, name = "origin", url = remote_path)
  repo_path
}

test_that("dp_push pushes the current branch to the remote", {
  withr::local_envvar(GITHUB_PAT = "dummy")
  remote_path <- withr::local_tempdir("dp_push_remote")
  git2r::init(remote_path, bare = TRUE)
  repo_path <- local_push_repo(remote_path)

  expect_true(dp_push(project_path = repo_path))

  remote_sha <- git2r::sha(git2r::branches(git2r::repository(remote_path))$main)
  local_sha <- git2r::sha(git2r::repository_head(git2r::repository(repo_path)))
  expect_identical(remote_sha, local_sha)
})

test_that("dp_push errors when git2r fails to push", {
  withr::local_envvar(GITHUB_PAT = "dummy")
  repo_path <- local_push_repo(file.path(tempdir(), "no-such-remote.git"))

  expect_error(
    dp_push(project_path = repo_path),
    "Check that the remote repository exists"
  )
})

test_that("dp_push errors when the remote does not move", {
  withr::local_envvar(GITHUB_PAT = "dummy")
  remote_path <- withr::local_tempdir("dp_push_remote")
  git2r::init(remote_path, bare = TRUE)
  repo_path <- local_push_repo(remote_path)

  # Simulate a server-side rejection: git2r::push() returns without error but
  # the remote branch is never updated.
  local_mocked_bindings(push = function(...) invisible(NULL), .package = "git2r")

  expect_error(
    dp_push(project_path = repo_path),
    "remote refused the push"
  )
})

test_that("dp_push reports the git2r error and suggests proxy = TRUE only when proxy is not set", {
  withr::local_envvar(GITHUB_PAT = "dummy")
  # The remote is never initialised: git2r::push() is mocked to fail.
  remote_path <- withr::local_tempdir("dp_push_remote")
  repo_path <- local_push_repo(remote_path)

  # Braces in the message check that it is not interpolated by cli.
  local_mocked_bindings(
    push = function(...) stop("failed to connect {ref}"),
    .package = "git2r"
  )

  err <- expect_error(dp_push(project_path = repo_path))
  expect_match(conditionMessage(err), "failed to connect {ref}", fixed = TRUE)
  expect_match(conditionMessage(err), "Retry with", fixed = TRUE)

  err <- expect_error(dp_push(project_path = repo_path, proxy = TRUE))
  expect_no_match(conditionMessage(err), "Retry with", fixed = TRUE)
})

test_that("dp_push passes proxy through to git2r", {
  withr::local_envvar(GITHUB_PAT = "dummy")
  remote_path <- withr::local_tempdir("dp_push_remote")
  git2r::init(remote_path, bare = TRUE)
  repo_path <- local_push_repo(remote_path)

  proxies <- list()
  real_push <- git2r::push
  real_remote_ls <- git2r::remote_ls
  local_mocked_bindings(
    push = function(..., proxy = NULL) {
      proxies$push <<- proxy
      real_push(...)
    },
    remote_ls = function(..., proxy = NULL) {
      proxies$remote_ls <<- proxy
      real_remote_ls(...)
    },
    .package = "git2r"
  )

  dp_push(project_path = repo_path, proxy = TRUE)
  expect_true(proxies$push)
  expect_true(proxies$remote_ls)
})
