response_levels <- c("no", "yes")

response <- function(x) {
  y <- factor(x, levels = response_levels)
  if (!length(y) || anyNA(y)) stop("Expected nonmissing outcome labels 'no' or 'yes'.")
  y
}

bank_predictors <- function(data) {
  # Select the documented bank-additional inputs available without call duration.
  numeric_fields <- c("age", "campaign", "pdays", "previous", "emp.var.rate",
                      "cons.price.idx", "cons.conf.idx", "euribor3m", "nr.employed")
  categories <- c("job", "marital", "education", "default", "housing", "loan",
                  "contact", "month", "day_of_week", "poutcome")
  fields <- c(numeric_fields, categories)
  missing <- setdiff(fields, names(data))
  if (length(missing)) stop("Missing predictors: ", paste(missing, collapse = ", "))
  x <- data[fields]
  if (!nrow(x) || anyNA(x)) stop("Predictors must contain complete rows.")
  valid_numeric <- vapply(x[numeric_fields], function(v) is.numeric(v) && all(is.finite(v)),
                          logical(1))
  if (!all(valid_numeric)) {
    stop("Invalid numeric predictor: ", paste(numeric_fields[!valid_numeric], collapse = ", "))
  }
  if (any(x$campaign < 0 | x$previous < 0)) stop("Contact counts must be nonnegative.")
  x[categories] <- lapply(x[categories], as.character)
  x$prior_contact <- ifelse(x$pdays == 999, "no", "yes")
  x$pdays <- NULL
  x$campaign <- log1p(x$campaign)
  x$previous <- log1p(x$previous)
  x
}

fit_knn <- function(data, seed = 123) {
  labels <- response(data$y)
  class_sizes <- table(labels)
  if (min(class_sizes) == 0) stop("Training requires examples from both classes.")
  x <- bank_predictors(data)
  # Filter whole source predictors before encoding so surviving nominal levels
  # are treated symmetrically by Euclidean distance.
  recipe <- recipes::recipe(~ ., data = x) |>
    recipes::step_nzv(recipes::all_predictors()) |>
    recipes::step_normalize(recipes::all_numeric_predictors()) |>
    recipes::step_novel(recipes::all_nominal_predictors(), new_level = ".novel") |>
    recipes::step_dummy(recipes::all_nominal_predictors(), one_hot = TRUE)
  encoder <- recipes::prep(recipe, training = x, retain = FALSE)

  set.seed(seed)
  selected <- unlist(lapply(split(seq_along(labels), labels), function(ids) {
    ids[sample.int(length(ids), min(class_sizes))]
  }), use.names = FALSE)
  training_x <- recipes::bake(encoder, new_data = x[selected, , drop = FALSE], composition = "matrix")
  list(encoder = encoder, x = training_x, labels = labels[selected])
}

encode_knn <- function(model, new_data) {
  recipes::bake(model$encoder, new_data = bank_predictors(new_data), composition = "matrix")
}

predict_votes <- function(model, x, k, seed = 123) {
  if (k < 1 || k > nrow(model$x) || k != as.integer(k)) stop("k is outside the training sample.")
  # class::knn can break tied votes randomly even for odd k when distances tie.
  set.seed(seed)
  pred <- class::knn(model$x, x, model$labels, k = k, prob = TRUE, use.all = TRUE)
  winner_vote <- attr(pred, "prob")
  data.frame(label = response(pred), yes_vote = ifelse(pred == "yes", winner_vote, 1 - winner_vote))
}

evaluate_votes <- function(observed, votes) {
  actual <- response(observed)
  predicted <- response(votes$label)
  stopifnot(length(actual) == nrow(votes), all(is.finite(votes$yes_vote)),
            all(votes$yes_vote >= 0 & votes$yes_vote <= 1))
  counts <- table(Actual = actual, Predicted = predicted)
  if (any(rowSums(counts) == 0)) stop("Both observed classes are required to evaluate ROC AUC.")
  tp <- unname(counts["yes", "yes"])
  fp <- unname(counts["no", "yes"])
  fn <- unname(counts["yes", "no"])
  sensitivity <- tp / (tp + fn)
  specificity <- counts["no", "no"] / sum(counts["no", ])
  auc <- pROC::auc(actual, votes$yes_vote, levels = response_levels, direction = "<", quiet = TRUE)
  metrics <- c(
    Accuracy = sum(diag(counts)) / sum(counts), Sensitivity = sensitivity, Specificity = specificity,
    "Balanced accuracy" = (sensitivity + specificity) / 2,
    Precision = if (tp + fp > 0) tp / (tp + fp) else NA_real_,
    F1 = 2 * tp / (2 * tp + fp + fn), AUC = as.numeric(auc)
  )
  list(metrics = metrics, counts = counts)
}
