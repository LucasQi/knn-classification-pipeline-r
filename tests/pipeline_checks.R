# Run from the repository root with Rscript tests/pipeline_checks.R.
source("analysis/knn_helpers.R")
raw <- read.csv("data/training_data.csv", nrows = 80)
raw$job <- rep(c("admin", "manager", "services", "manager"), 20)
raw$y <- rep(c("yes", "no", "no", "no"), 20)
model <- fit_knn(raw)
stopifnot(all(table(model$labels) == 20))

# Category mismatches must cost the same regardless of the reference category.
probe <- raw[rep(1, 4), ]
probe$job <- c("admin", "manager", "services", "unseen occupation")
probe$y <- NULL
encoded <- encode_knn(model, probe)
stopifnot(nrow(encoded) == 4, all(as.numeric(dist(encoded))^2 > 1.99999),
          all(as.numeric(dist(encoded))^2 < 2.00001))
expected_age <- (probe$age - mean(raw$age)) / sd(raw$age)
stopifnot(isTRUE(all.equal(unname(encoded[, "age"]), expected_age)))
probe$duration <- 1000000
stopifnot(identical(encoded, encode_knn(model, probe)))
broken <- probe
broken$age[2] <- NA_real_
stopifnot(inherits(try(encode_knn(model, broken), silent = TRUE), "try-error"))

# A perfectly reversed positive-class ranking must score zero AUC.
truth <- c("no", "no", "yes", "yes")
reversed <- data.frame(label = c("yes", "yes", "no", "no"), yes_vote = c(.9, .8, .2, .1))
stopifnot(evaluate_votes(truth, reversed)$metrics["AUC"] == 0)
always_no <- data.frame(label = rep("no", 4), yes_vote = rep(0, 4))
baseline <- evaluate_votes(truth, always_no)
stopifnot(baseline$metrics["Balanced accuracy"] == .5,
          baseline$metrics["F1"] == 0, is.na(baseline$metrics["Precision"]),
          baseline$counts["yes", "no"] == 2)
# Recover the positive fraction even when "no" wins the neighborhood.
tiny <- list(x = matrix(c(0, 1, 2, 20, 21, 22), ncol = 1),
             labels = response(c("no", "no", "yes", "yes", "yes", "no")))
mixed <- predict_votes(tiny, matrix(c(1, 21), ncol = 1), k = 3)
stopifnot(identical(as.character(mixed$label), c("no", "yes")),
          isTRUE(all.equal(mixed$yes_vote, c(1/3, 2/3))))
# A seeded tie should give identical labels and scores on repeated calls.
tied_model <- list(x = matrix(0, nrow = 4, ncol = 1),
                   labels = factor(c("no", "yes", "no", "yes"), levels = c("no", "yes")))
votes <- predict_votes(tied_model, matrix(0, 10, 1), k = 1)
invisible(runif(1))
stopifnot(identical(votes, predict_votes(tied_model, matrix(0, 10, 1), k = 1)),
          all(votes$yes_vote == .5))
message("Pipeline checks passed.")
