# Text Stress Model Metrics

Dataset: backend/data/text_stress_dataset.csv
Rows: 360
Label counts: {'0': 120, '1': 120, '2': 120}
Sentence type counts: {'Stressful': 240, 'Normal': 67, 'Enjoyment': 53}
Model: TF-IDF (1-2 grams) + Logistic Regression

Dataset note: Custom English short sentence dataset for app like speech. Starter rows plus expanded rows. Dreaddit is not included in this app model dataset because Dreaddit posts are long Reddit texts, not short spoken sentences.

## 5 fold cross validation
- Accuracy: 0.886
- Macro F1: 0.887
- Confusion matrix, rows true Low Medium High and columns predicted Low Medium High: [[120, 0, 0], [16, 100, 4], [18, 3, 99]]

```text
              precision    recall  f1-score   support

         Low      0.779     1.000     0.876       120
      Medium      0.971     0.833     0.897       120
        High      0.961     0.825     0.888       120

    accuracy                          0.886       360
   macro avg      0.904     0.886     0.887       360
weighted avg      0.904     0.886     0.887       360

```

## Holdout 80/20 split
- Train rows: 288
- Test rows: 72
- Accuracy: 0.889
- Macro F1: 0.891

## Example predictions
- "I am very worried and I cannot sleep." -> High {'Low': 0.215, 'Medium': 0.198, 'High': 0.587}
- "I am happy and enjoying my day." -> Low {'Low': 0.737, 'Medium': 0.126, 'High': 0.138}
- "I am going to university tomorrow." -> Low {'Low': 0.674, 'Medium': 0.158, 'High': 0.167}
- "I feel a little tired and nervous about my exam." -> Medium {'Low': 0.058, 'Medium': 0.808, 'High': 0.134}
- "I feel calm and ready to work today." -> Low {'Low': 0.82, 'Medium': 0.09, 'High': 0.09}
- "I am in a panic and my heart is beating very fast." -> High {'Low': 0.302, 'Medium': 0.135, 'High': 0.564}
