# properly checks valid repository 

    Code
      data_object <- list()
      path <- "/nonexistent/dp"
      dp_write(data_object, project_path = path)
    Condition
      Error in `dp_write()`:
      ! Not a dp repository. Run `dp_repository_check("/nonexistent/dp")` for details

# properly checks data object class

    Code
      data_object <- list()
      path <- withr::local_tempdir()
      dp_write(data_object, project_path = path)
    Condition
      Error in `dp_write()`:
      ! dp_write requires and data_object of class dp! Use dp_structure to build a properly formatted dp

