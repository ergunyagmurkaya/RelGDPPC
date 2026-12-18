source("renv/activate.R")

# Automatically synchronise Git repository in RStudio

if (interactive() && Sys.getenv("RSTUDIO") == "1" &&
    dir.exists(".git") && nzchar(Sys.which("git"))) {
  
  git_status <- system("git status --porcelain", intern = TRUE)
  
  if (length(git_status) == 0) {
    system("git pull --ff-only")
  } else {
    message("Automatic Git pull skipped: local changes detected.")
  }
}
