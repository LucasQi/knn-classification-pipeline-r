# Predicting term-deposit subscriptions with KNN in R

Can a bank identify likely subscribers before it knows how long a marketing call will
last? I built this k-nearest neighbors (KNN) pipeline for a five-person AMS 580
classification project at Stony Brook University. The results below come from a
portfolio reanalysis of my individual work on preprocessing, class balancing,
model selection and evaluation.

**On 8,237 held-out records, KNN identified 552 of the 928 subscribers (59.5%) and
flagged 1,148 non-subscribers.** Always predicting “no” achieved 88.7% accuracy
because subscriptions were uncommon. That baseline missed every subscriber.
KNN achieved 81.5% accuracy and improved balanced accuracy from 0.500 to **0.719**.
Its precision was 32.5%, or about one subscriber per three positive predictions.

![KNN detects subscribers that the majority-class baseline misses. The chart compares balanced accuracy, sensitivity, specificity, accuracy, F1 and AUC.](docs/images/knn_test_metrics.png)

**[Read the full analysis on GitHub](analysis/knn_classification.md)** ·
[View the notebook](analysis/knn_classification.Rmd) ·
[Inspect the preprocessing and scoring code](analysis/knn_helpers.R)

## How the model was selected

1. Start with the course training CSV, remove nine repeated full records, and make a
   stratified 75/25 fitting and validation split. Exclude call duration because it is
   only known after the call.
2. Learn the preprocessing on the fitting rows. Standardize numeric features,
   encode nominal categories symmetrically for distance calculations, and draw a
   balanced KNN reference sample. Validation and test keep their class proportions.
3. Compare **k = 5, 11, 21, 31 and 41**. **k = 41** had the highest validation
   balanced accuracy (0.750). Refit using the full deduplicated development file,
   then evaluate on the supplied test CSV.

The report includes all five validation results, the held-out confusion matrix
and the effect of repeated test records. The course split evaluates historical
campaigns. Performance on future campaigns or previously unseen customers is unknown.

## Reproduce the analysis

Both CSVs are included. The reference run used R 4.6.0 and Pandoc 3.8.3.
The rendered report lists the R package versions. Run these commands from a terminal
with R and Pandoc available.

```sh
git clone https://github.com/LucasQi/knn-classification-pipeline-r.git
cd knn-classification-pipeline-r
Rscript -e "install.packages(c('caret', 'class', 'recipes', 'pROC', 'ggplot2', 'knitr', 'rmarkdown'), repos='https://cloud.r-project.org')"
Rscript tests/pipeline_checks.R
Rscript -e "rmarkdown::render('analysis/knn_classification.Rmd', output_format='github_document')"
```

Open `analysis/knn_classification.md` to see the results. To create the HTML report
with expandable code, run `Rscript -e "rmarkdown::render('analysis/knn_classification.Rmd')"`
or open the notebook in RStudio and choose **Knit to HTML**.

## Data credit

S. Moro, P. Rita and P. Cortez (2014), *Bank Marketing*, UCI Machine Learning
Repository. The course CSVs split the 41,188 records in `bank-additional-full.csv`
into training and testing files. The target `y` records whether the client
subscribed to a term deposit. [Dataset and citation](https://doi.org/10.24432/C5K306) ·
[CC BY 4.0 license](https://creativecommons.org/licenses/by/4.0/)
