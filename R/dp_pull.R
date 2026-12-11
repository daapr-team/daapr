#' @title Pull data product from a remote repo
#' @description This command pulls the data product from a remote repo
#' @inheritParams project_path_resolve
#' @return `TRUE` when the pull succeeds. Errors if the pull fails.
#' @examples \dontrun{
#' Sys.setenv("GITHUB_PAT" = keyring::key_get("GITHUB_PAT"))
#' dp_pull()
#' }
#' @export
dp_pull <- function(project_path = ".") {
  project_path <- project_path_resolve(project_path)
  if (nchar(Sys.getenv("GITHUB_PAT")) == 0) {
    cli::cli_abort(c(
      "Could not pull: {.envvar GITHUB_PAT} is not set.",
      "i" = "Set it with {.code Sys.setenv(GITHUB_PAT = <your GitHub personal access token>)} and retry."
    ))
  }

  cred <- git2r::cred_token()

  if (!is_valid_dp_repository(project_path)) {
    cli::cli_abort(c(
      "Could not pull: {.path {project_path}} is not a valid data product repository."
    ))
  }

  # Errors raised from the tryCatch handler below should be reported as coming
  # from dp_pull(), not from the handler.
  dp_pull_env <- environment()

  tryCatch(
    {
      git2r::pull(repo = project_path, credentials = cred)
    },
    error = function(cond) {
      pull_error <- conditionMessage(cond)
      cli::cli_abort(c(
        "{pull_error}",
        "i" = "Check that {.envvar GITHUB_PAT} is set to a valid token.",
        "i" = "If the pull timed out or could not connect, a proxy or VPN may be blocking it."
      ), call = dp_pull_env)
    }
  )
  return(TRUE)
}
