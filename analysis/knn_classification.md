Predicting term-deposit subscriptions with k-nearest neighbors
================
Fei Qi

Can a bank identify likely subscribers without knowing how long a
marketing call will last? I built the k-nearest neighbors (KNN)
classifier for a five-person AMS 580 project at Stony Brook University.
Each row is a campaign record. The positive outcome, `yes`, means the
client subscribed to a term deposit.

## Data and evaluation design

The course supplied training and test CSVs from the 41,188-row
`bank-additional-full` dataset. Their combined records match the UCI
source, including repeated rows. The columns cover customer
characteristics, campaign history and economic indicators. Call duration
is excluded because it is only known once the call ends. [UCI Bank
Marketing dataset](https://doi.org/10.24432/C5K306)

The supplied training file contains 32,951 rows. Removing 9 repeated
full records before splitting keeps exact copies from entering both
sides of the validation split. Stratifying on the outcome assigned
24,708 records to fitting and 8,234 to validation.

## Choosing the neighborhood

For each fit, the preprocessing uses only the fitting partition. It
converts `pdays = 999` into a prior-contact indicator, log-transforms
the two contact counts, filters near-zero-variance source variables and
standardizes the retained numeric predictors. Each retained category
gets its own indicator, so changing between two levels contributes the
same squared distance whichever pair is compared. A new category at
prediction time gets a dedicated indicator.

The filter drops the prior-contact indicator in the reference run
because nearly all fitting records share the same value.

KNN uses Euclidean distance. The reference sample contains equal numbers
from each class, sampled without replacement. Validation retains the
course prevalence. The score for `yes` is the fraction of neighboring
votes for subscription. The balanced reference sample means this
fraction is not a calibrated subscription probability.

|   k | Accuracy | Sensitivity | Specificity | Balanced accuracy | Precision |    F1 |   AUC |
|----:|---------:|------------:|------------:|------------------:|----------:|------:|------:|
|   5 |    0.738 |       0.687 |       0.744 |             0.716 |     0.254 | 0.371 | 0.761 |
|  11 |    0.779 |       0.681 |       0.791 |             0.736 |     0.293 | 0.409 | 0.776 |
|  21 |    0.805 |       0.662 |       0.824 |             0.743 |     0.323 | 0.434 | 0.790 |
|  31 |    0.815 |       0.660 |       0.835 |             0.747 |     0.336 | 0.446 | 0.798 |
|  41 |    0.822 |       0.658 |       0.843 |             0.750 |     0.347 | 0.454 | 0.798 |

The criterion is balanced accuracy, the mean of the subscription
detection rate (sensitivity) and the non-subscription detection rate
(specificity). The smaller neighborhood wins an exact tie. Of the five
candidates, **k = 41** scored highest at **0.750**. This comparison
covers only the five course grid values.

<figure>
<img src="../docs/images/knn_validation_by_k.png"
alt="Validation balanced accuracy for the five neighborhood sizes. The selected size is highlighted." />
<figcaption aria-hidden="true">Validation balanced accuracy for the five
neighborhood sizes. The selected size is highlighted.</figcaption>
</figure>

## Held-out test results

After selecting k, I refit the preprocessing and resampled the reference
set using the full deduplicated development file. I used the selected
model to score each row in the provided test file once. The metrics and
charts reuse that one set of predictions. A classifier that always
predicts the most frequent development outcome supplies the baseline.

|  | Accuracy | Sensitivity | Specificity | Balanced accuracy | Precision | F1 | AUC |
|:---|---:|---:|---:|---:|---:|---:|---:|
| KNN | 0.815 | 0.595 | 0.843 | 0.719 | 0.325 | 0.42 | 0.77 |
| Majority class | 0.887 | 0.000 | 1.000 | 0.500 | — | 0.00 | 0.50 |

The final reference set has 3,711 records per class. Of the 8,237 test
records, 928 (11.3%) are subscriptions. Always predicting **no** gets
88.7% accuracy and detects zero subscriptions. Precision is undefined
when there are no positive predictions. ROC AUC measures the ranking
with larger vote shares assigned to the positive class.

<figure>
<img src="../docs/images/knn_test_metrics.png"
alt="KNN and the majority baseline on six held-out metrics, including sensitivity and balanced accuracy." />
<figcaption aria-hidden="true">KNN and the majority baseline on six
held-out metrics, including sensitivity and balanced
accuracy.</figcaption>
</figure>

### Which predictions were wrong?

|     | Predicted no | Predicted yes |
|:----|-------------:|--------------:|
| no  |         6161 |          1148 |
| yes |          376 |           552 |

Rows give the observed subscription outcome.

<figure>
<img src="../docs/images/knn_confusion_matrix.png"
alt="Observed versus predicted subscription counts. The two off-diagonal cells are the errors." />
<figcaption aria-hidden="true">Observed versus predicted subscription
counts. The two off-diagonal cells are the errors.</figcaption>
</figure>

KNN detected **552** subscriptions and missed **376**. It also flagged
**1,148** non-subscribers. Of the records predicted to subscribe,
**32.5%** did.

## Limits of the comparison

The course split spans the same historical campaigns. Customer
identifiers are unavailable, so it cannot establish performance on new
customers or future campaigns. Exact duplicate rows are identifiable
even without an ID.

As a sensitivity check after scoring, excluding test records repeated in
development or earlier in the test file removes 3 rows. On the remaining
8,234 rows, balanced accuracy is 0.719. The primary results above
include the full supplied test set.

## Reproduction environment

| Software  | Version  |
|:----------|:---------|
| R         | 4.6.0    |
| Pandoc    | 3.8.3    |
| caret     | 7.0.1    |
| class     | 7.3.23   |
| recipes   | 1.3.2    |
| pROC      | 1.19.0.1 |
| ggplot2   | 4.0.3    |
| knitr     | 1.51     |
| rmarkdown | 2.31     |
