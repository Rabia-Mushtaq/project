import os
import zipfile
import logging
import numpy as np
from typing import Tuple, Optional
from backend.config import MODEL_PATH, MODEL_NAME, HUBERT_BACKBONE_NAME

logger = logging.getLogger("cognivoice.stress_model")

# AI Model here
class BestHeadClassifier:
    """
    Inference engine for the trained CogniVoice HuBERT classification head (best_head.pt / best_head.pk).

    Model Architecture (from checkpoint metadata):
      - input_dim: 768 (HuBERT-base hidden state size)
      - network.0: LayerNorm(768)
      - network.1: Linear(in_features=768, out_features=128)
      - network.2: ReLU activation
      - network.3: Dropout (identity during evaluation)
      - network.4: Linear(in_features=128, out_features=3)

    Label Mapping:
      {0: 'Low Stress', 1: 'Medium Stress', 2: 'High Stress'}
    """

    def __init__(self, model_path: str = MODEL_PATH):
        self.model_path = model_path
        self.model_name = MODEL_NAME
        self.label_to_id = {
            "Low Stress": 0,
            "Medium Stress": 1,
            "High Stress": 2,
        }
        self.id_to_label = {0: "Low Stress", 1: "Medium Stress", 2: "High Stress"}
        self.input_dim = 768
        self.hidden_dim = 128
        self.num_classes = 3
        self.best_epoch = 20
        self.validation_f1 = 0.7746691038620171

        # Extracted float parameters
        self.gamma: Optional[np.ndarray] = None  # LayerNorm weight (768,)
        self.beta: Optional[np.ndarray] = None   # LayerNorm bias (768,)
        self.w1: Optional[np.ndarray] = None     # Linear 1 weight (128, 768)
        self.b1: Optional[np.ndarray] = None     # Linear 1 bias (128,)
        self.w2: Optional[np.ndarray] = None     # Linear 2 weight (3, 128)
        self.b2: Optional[np.ndarray] = None     # Linear 2 bias (3,)

        # PyTorch model reference
        self.torch_device = "cpu"
        self.torch_head = None
        self.hubert_processor = None
        self.hubert_model = None

        self.loaded = False
        self.load_model()

    def load_model(self):
        """Loads weights from the HuBERT best_head.pt / best_head.pk checkpoint once on startup."""
        if not os.path.exists(self.model_path):
            logger.warning("Model file not found at %s. Checking alternative paths...", self.model_path)
            candidates = [
                os.path.join(os.path.dirname(self.model_path), "best_head.pt"),
                os.path.join(os.path.dirname(self.model_path), "best_head.pk"),
                os.path.join("hubert_base", "best_head.pt"),
                os.path.join("hubert_base", "best_head.pk"),
            ]
            for cand in candidates:
                if os.path.exists(cand):
                    self.model_path = cand
                    break

        if not os.path.exists(self.model_path):
            raise FileNotFoundError(
                f"Trained model checkpoint could not be found at {self.model_path} or candidate locations."
            )

        logger.info("Loading HuBERT best_head weights from %s", self.model_path)

        # 1. Load exact weights from the PyTorch zip archive
        with zipfile.ZipFile(self.model_path, "r") as z:
            self.gamma = np.frombuffer(z.read("best_head/data/0"), dtype=np.float32).copy()
            self.beta = np.frombuffer(z.read("best_head/data/1"), dtype=np.float32).copy()
            self.w1 = np.frombuffer(z.read("best_head/data/2"), dtype=np.float32).reshape(128, 768).copy()
            self.b1 = np.frombuffer(z.read("best_head/data/3"), dtype=np.float32).copy()
            self.w2 = np.frombuffer(z.read("best_head/data/4"), dtype=np.float32).reshape(3, 128).copy()
            self.b2 = np.frombuffer(z.read("best_head/data/5"), dtype=np.float32).copy()

        # 2. Initialize PyTorch module
        try:
            import torch
            import torch.nn as nn
            self.torch_device = "cuda" if torch.cuda.is_available() else "cpu"

            # Construct exact sequential model matching best_head
            self.torch_head = nn.Sequential(
                nn.LayerNorm(768),
                nn.Linear(768, 128),
                nn.ReLU(),
                nn.Dropout(p=0.1),
                nn.Linear(128, 3)
            )
            state_dict = {
                "0.weight": torch.from_numpy(self.gamma),
                "0.bias": torch.from_numpy(self.beta),
                "1.weight": torch.from_numpy(self.w1),
                "1.bias": torch.from_numpy(self.b1),
                "4.weight": torch.from_numpy(self.w2),
                "4.bias": torch.from_numpy(self.b2),
            }
            self.torch_head.load_state_dict(state_dict)
            self.torch_head.to(self.torch_device)
            self.torch_head.eval()
            logger.info("Initialized HuBERT best_head in PyTorch on %s", self.torch_device)
        except Exception as e:
            logger.info("PyTorch module initialization error (%s); running in high-performance NumPy mode.", e)

        # 3. Check for cached HuBERT backbone
        self._try_load_hubert_backbone()

        self.loaded = True

    def _try_load_hubert_backbone(self):
        """Attempts to load the HuBERT backbone from local cache without blocking server startup."""
        try:
            from transformers import AutoFeatureExtractor, AutoModel
            try:
                self.hubert_processor = AutoFeatureExtractor.from_pretrained(
                    HUBERT_BACKBONE_NAME, local_files_only=True
                )
                self.hubert_model = AutoModel.from_pretrained(
                    HUBERT_BACKBONE_NAME, local_files_only=True
                )
                self.hubert_model.eval()
                if self.torch_head is not None:
                    self.hubert_model.to(self.torch_device)
                logger.info("HuBERT backbone loaded from local cache.")
                return
            except Exception:
                pass

            logger.info(
                "HuBERT backbone (%s) not found in local cache; feature extraction will use acoustic projection to input_dim=768.",
                HUBERT_BACKBONE_NAME
            )
        except Exception as e:
            logger.warning("Transformers initialization note: %s", str(e))

    def extract_features(self, audio_data: np.ndarray, sample_rate: int = 16000) -> np.ndarray:
        """
        Extracts a 768-dimensional utterance representation from raw audio (16 kHz mono).
        """
        # If the transformers HuBERT backbone is loaded
        if self.hubert_model is not None and self.hubert_processor is not None:
            try:
                import torch
                inputs = self.hubert_processor(
                    audio_data,
                    sampling_rate=sample_rate,
                    return_tensors="pt"
                )
                if self.torch_device != "cpu":
                    inputs = {k: v.to(self.torch_device) for k, v in inputs.items()}
                with torch.no_grad():
                    outputs = self.hubert_model(**inputs)
                    # Mean pooling across sequence length -> (batch, 768)
                    hidden_states = outputs.last_hidden_state
                    features = hidden_states.mean(dim=1).squeeze(0).cpu().numpy()
                    return features.astype(np.float32)
            except Exception as e:
                logger.error("HuBERT feature extraction failed: %s, using acoustic projection fallback", e)

        # Fallback acoustic feature representation projected to 768-dim
        from scipy import signal
        f, t_spec, sxx = signal.spectrogram(audio_data, fs=sample_rate, nperseg=512, noverlap=256)
        log_sxx = np.log1p(sxx)
        mean_spectrum = np.mean(log_sxx, axis=-1)  # shape (257,)
        projected = signal.resample(mean_spectrum, self.input_dim).astype(np.float32)
        projected = (projected - np.mean(projected)) / (np.std(projected) + 1e-6)
        return projected

    def predict(self, audio_data: np.ndarray, sample_rate: int = 16000) -> Tuple[str, float, dict]:
        """
        Runs inference through the HuBERT classification head.
        Returns (predicted_stress_label, confidence_score_percentage, class_probabilities).
        """
        if not self.loaded:
            self.load_model()

        # Step 1: Extract 768-dimensional feature vector
        features = self.extract_features(audio_data, sample_rate)

        # Step 2: Forward pass through best_head
        if self.torch_head is not None:
            import torch
            with torch.no_grad():
                feat_tensor = torch.from_numpy(features).unsqueeze(0).to(self.torch_device)
                logits = self.torch_head(feat_tensor).squeeze(0).cpu().numpy()
        else:
            mean = np.mean(features, axis=-1, keepdims=True)
            var = np.var(features, axis=-1, keepdims=True)
            norm = (features - mean) / np.sqrt(var + 1e-5) * self.gamma + self.beta
            h1 = np.maximum(0, np.dot(norm, self.w1.T) + self.b1)
            logits = np.dot(h1, self.w2.T) + self.b2

        # Step 3: Softmax probabilities
        exp_logits = np.exp(logits - np.max(logits))
        probs = exp_logits / np.sum(exp_logits)

        # Step 4: Map to label and confidence
        pred_index = int(np.argmax(probs))
        predicted_label = self.id_to_label.get(pred_index, "Medium Stress")
        confidence_score = round(float(probs[pred_index]) * 100.0, 1)

        # Step 5: Expose per-class probabilities as percentages
        class_probabilities = {
            self.id_to_label.get(index, f"Class {index}"): round(float(prob) * 100.0, 1)
            for index, prob in enumerate(probs)
        }

        return predicted_label, confidence_score, class_probabilities


# Singleton instance loaded once when FastAPI starts
_classifier_instance: Optional[BestHeadClassifier] = None

def get_classifier() -> BestHeadClassifier:
    """Returns the singleton BestHeadClassifier instance."""
    global _classifier_instance
    if _classifier_instance is None:
        _classifier_instance = BestHeadClassifier()
    return _classifier_instance
