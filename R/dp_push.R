#' @title Push data product to remote repo
#' @description This command pushes the data product to the remote
#' @inheritParams project_path_resolve
#' @param remote_alias use only to overwrite default alias, or if no default
#' remote alias has been configured (e.g. legacy).
#' @param remote_url use only to overwrite default URL, or if no default remote
#' URL has been configured (e.g. legacy).
#' @param proxy Proxy settings passed to [git2r::push()]. `NULL` (the
#' default) uses no proxy, `TRUE` auto-detects the proxy from the git
#' configuration, and a string gives the proxy URL. Set `proxy = TRUE` if
#' pushes time out behind a corporate proxy.
#' @return `TRUE` when the push succeeds. Errors if the push fails
#' or if the remote does not end up at the local commit (for example when the
#' server refuses the push).
#' @examples \dontrun{
#' dp_push(project_path = ".")
#' dp_push(project_path = ".", proxy = TRUE)
#' }
#' @export
dp_push <- function(project_path = ".",
                    remote_alias = character(0),
                    remote_url = character(0),
                    proxy = NULL) {
  project_path <- project_path_resolve(project_path)
  if (nchar(Sys.getenv("GITHUB_PAT")) == 0) {
    cli::cli_abort(c(
      "Could not push: {.envvar GITHUB_PAT} is not set.",
      "i" = "Set it with {.code Sys.setenv(GITHUB_PAT = <your GitHub personal access token>)} and retry."
    ))
  }

  repo <- git2r::repository(path = project_path)
  cred <- git2r::cred_token()

  # Use the given remote URL, or else the project's configured one; error if
  # neither exists.
  if (length(remote_url) == 0) {
    remote_url <- git2r::remote_url(repo = repo)
    if (length(remote_url) == 0) {
      cli::cli_abort(c(
        "Could not push: no git remote is configured for {.path {project_path}}.",
        "i" = "Add a remote, or pass {.arg remote_url}."
      ))
    }
  }

  # Pick the remote to push to. With no alias given, use the project's
  # configured remote (falling back to "origin"). With an alias given, add it
  # to the project's repo first if it doesn't exist there yet.
  if (length(remote_alias) == 0) {
    remote_alias <- git2r::remotes(repo = repo)
    if (length(remote_alias) == 0) {
      remote_alias <- "origin"
    }
  } else {
    if (!remote_alias %in% git2r::remotes(repo = repo)) {
      git2r::remote_add(repo = repo, name = remote_alias, url = remote_url)
    }
  }

  # TODO: evaluate behavior if there are multiple remotes

  current_branch <- git2r::repository_head(repo)
  branch_name <- current_branch$name
  branch_ref <- paste0("refs/heads/", branch_name)

  # Errors raised from the tryCatch handler below should be reported as coming
  # from dp_push(), not from the handler.
  dp_push_env <- environment()

  remote_refs <- tryCatch(
    {
      git2r::push(
        object = repo, name = remote_alias,
        refspec = branch_ref,
        set_upstream = TRUE, credentials = cred,
        proxy = proxy
      )
      # git2r::push() does not raise an error when the server refuses the
      # update (e.g. a pre-receive hook rejecting a large file), so read the
      # remote back to confirm the branch actually moved.
      git2r::remote_ls(
        name = remote_alias, repo = repo,
        credentials = cred, proxy = proxy
      )
    },
    error = function(cond) {
      push_error <- conditionMessage(cond)
      hints <- c(
        "i" = "Check that the remote repository exists: {.path {remote_url}}",
        "i" = "Check that {.envvar GITHUB_PAT} is set to a valid token.",
        "i" = "If the push timed out or could not connect, a proxy or VPN may be blocking it."
      )
      if (is.null(proxy)) {
        hints <- c(hints, " " = "Retry with {.code proxy = TRUE}.")
      }
      cli::cli_abort(c("{push_error}", hints), call = dp_push_env)
    }
  )

  remote_sha <- unname(remote_refs[branch_ref])
  local_sha <- git2r::sha(current_branch)
  if (is.na(remote_sha) || !identical(remote_sha, local_sha)) {
    cli::cli_abort(c(
      "Could not push branch {.val {branch_name}} to {.val {remote_alias}}: the remote refused the push.",
      "i" = "Run {.code git push} in a terminal to see why (for example, a file over GitHub's size limit)."
    ))
  }

  return(TRUE)
}
