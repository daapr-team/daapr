#' @title Adds script templates
#' @description Adds the `targets` pipeline `dp_make.R`, the development
#'   journal `dp_journal.Rmd`, and `R/global.R` to the dp project repo, installs
#'   `targets`, and commits the files.
#' @inheritParams project_path_resolve
#' @param use_targets Deprecated. drake is no longer supported, and the
#'   templates always use targets.
#' @return repo
#' @export
dpcode_add <- function(project_path = ".", use_targets = deprecated()) {
  if (lifecycle::is_present(use_targets)) {
    lifecycle::deprecate_warn(
      when = "1.1.0",
      what = "dpcode_add(use_targets)",
      details = "drake is no longer supported; the templates always use targets."
    )
    if (isFALSE(use_targets)) {
      stop(cli::format_error(c(
        "The drake templates have been removed.",
        "i" = "Use the targets templates by omitting `use_targets`."
      )))
    }
  }

  project_path <- project_path_resolve(project_path)
  if (!fs::dir_exists(project_path)) {
    stop("project_path does not exist")
  }

  if (!is_valid_dp_repository(path = project_path)) {
    stop(cli::format_error(glue::glue(
      "Not a dp repository. Run ",
      "`dp_repository_check(\"{project_path}\")`",
      " for details"
    )))
  }

  if (!fs::dir_exists(fs::path(project_path, "R"))) {
    fs::dir_create(fs::path(project_path, "R"))
  }

  fs::file_copy(
    path = system.file("dp_make.R", package = "daapr"),
    new_path = fs::path(project_path, "dp_make.R")
  )
  fs::file_copy(
    path = system.file("dp_journal.Rmd", package = "daapr"),
    new_path = fs::path(project_path, "dp_journal.Rmd")
  )
  fs::file_copy(
    path = system.file("global_targets.R", package = "daapr"),
    new_path = fs::path(project_path, "R", "global.R"),
    overwrite = TRUE
  )
  renv::install(packages = c("targets"), prompt = FALSE)

  # snapshot with pkgs in global
  renv::snapshot(prompt = FALSE) # TODO: look into  explicitly adding pkgs

  # commit
  repo <- git2r::repository(path = project_path)
  git2r::add(
    repo = repo, path =
      fs::path(project_path, "dp_make.R")
  )
  git2r::add(
    repo = repo, path =
      fs::path(project_path, "dp_journal.Rmd")
  )
  git2r::add(
    repo = repo, path =
      fs::path(project_path, "R", "global.R")
  )
  git2r::add(
    repo = repo, path =
      fs::path(project_path, "renv.lock")
  )
  repo <- git2r::commit(
    repo = repo,
    message = "Added template code to dp project"
  )
  return(repo)
}
