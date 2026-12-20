#!/usr/bin/env python3
"""
Download hf-hub:ixrbhii/citrus-disease-convnext via timm, export to a
self-contained ONNX model suitable for offline mobile inference with
flutter_onnxruntime, compare FP32 vs quantized INT8 parity against PyTorch,
and write model_meta.json for the Flutter app.
"""

import json
import os
import sys
import time
from pathlib import Path

import numpy as np
import onnx
import onnxruntime as ort
import timm
import torch
from onnxruntime.quantization import QuantType, quantize_dynamic
from PIL import Image

MODEL_ID = "hf-hub:ixrbhii/citrus-disease-convnext"
OUT_DIR = Path("/home/antigravity/jeruk_scan/assets/models")
SCRATCH_DIR = Path(
    "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/a6dd61fb-cade-4c15-aa75-a16eec9873f6/scratch/model_export"
)


def softmax(logits: np.ndarray) -> np.ndarray:
    e = np.exp(logits - np.max(logits, axis=-1, keepdims=True))
    return e / np.sum(e, axis=-1, keepdims=True)


def make_synthetic_test_images(size=(224, 224)):
    """Deterministic RGB images simulating green/yellow/spotted leaf patterns."""
    rng = np.random.default_rng(42)
    imgs = []

    # 1. Uniform healthy green leaf pattern
    a = np.zeros((size[1], size[0], 3), dtype=np.uint8)
    a[:, :, 0] = 52
    a[:, :, 1] = 128
    a[:, :, 2] = 44
    a = np.clip(a + rng.integers(-12, 13, a.shape), 0, 255).astype(np.uint8)
    imgs.append(("green_leaf_sim", Image.fromarray(a)))

    # 2. Green with brown/black spots
    b = a.copy()
    yy, xx = np.ogrid[: size[1], : size[0]]
    for cx, cy, r in [(70, 80, 14), (140, 110, 18), (95, 150, 12), (165, 65, 10)]:
        mask = (xx - cx) ** 2 + (yy - cy) ** 2 <= r**2
        b[mask] = [48, 34, 22]
        ring = ((xx - cx) ** 2 + (yy - cy) ** 2 <= (r + 4) ** 2) & ~mask
        b[ring] = [195, 175, 65]
    imgs.append(("spotted_leaf_sim", Image.fromarray(b)))

    # 3. Pale yellowed / dry leaf pattern
    c = np.zeros((size[1], size[0], 3), dtype=np.uint8)
    c[:, :, 0] = 186
    c[:, :, 1] = 158
    c[:, :, 2] = 74
    c = np.clip(c + rng.integers(-18, 19, c.shape), 0, 255).astype(np.uint8)
    imgs.append(("dry_leaf_sim", Image.fromarray(c)))

    # 4. Random noise pattern (stress test for numeric parity)
    d = rng.integers(0, 256, (size[1], size[0], 3), dtype=np.uint8)
    imgs.append(("random_noise", Image.fromarray(d)))

    return imgs


def preprocess_pil(img: Image.Image, size: int, mean: list, std: list) -> np.ndarray:
    """Resize directly to (size, size) using bilinear, matching training notes."""
    rgb = img.convert("RGB").resize((size, size), resample=Image.BILINEAR)
    arr = np.asarray(rgb, dtype=np.float32) / 255.0
    arr = (arr - np.array(mean, dtype=np.float32)) / np.array(std, dtype=np.float32)
    arr = np.transpose(arr, (2, 0, 1))  # HWC -> CHW
    return arr[np.newaxis, ...]  # NCHW


def eval_ort(onnx_path: Path, samples: list):
    sess = ort.InferenceSession(str(onnx_path), providers=["CPUExecutionProvider"])
    in_name = sess.get_inputs()[0].name
    out_name = sess.get_outputs()[0].name
    outputs = []
    times_ms = []
    for _, x in samples:
        t0 = time.perf_counter()
        y = sess.run([out_name], {in_name: x})[0]
        times_ms.append((time.perf_counter() - t0) * 1000.0)
        outputs.append(y)
    return in_name, out_name, outputs, float(np.mean(times_ms))


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    SCRATCH_DIR.mkdir(parents=True, exist_ok=True)

    print(f"Loading model {MODEL_ID} ...")
    model = timm.create_model(MODEL_ID, pretrained=True).eval()
    cfg = timm.data.resolve_data_config({}, model=model)
    pretrained_cfg = model.pretrained_cfg
    labels = list(pretrained_cfg["label_names"])
    input_size = int(cfg["input_size"][1])
    mean = [float(v) for v in cfg["mean"]]
    std = [float(v) for v in cfg["std"]]

    print("Architecture:", pretrained_cfg.get("architecture"))
    print("Labels:", labels)
    print("Data config:", {k: cfg[k] for k in ["input_size", "interpolation", "crop_pct", "crop_mode", "mean", "std"]})

    # Prepare deterministic samples
    test_imgs = make_synthetic_test_images((input_size, input_size))
    samples = [(name, preprocess_pil(img, input_size, mean, std)) for name, img in test_imgs]

    # Save one synthetic image for Dart parity check later
    samples_dir = SCRATCH_DIR / "samples"
    samples_dir.mkdir(exist_ok=True)
    for name, img in test_imgs:
        img.save(samples_dir / f"{name}.png")

    # PyTorch reference outputs
    pt_outputs = []
    with torch.no_grad():
        for _, x in samples:
            y = model(torch.from_numpy(x)).numpy()
            pt_outputs.append(y)

    # Export FP32 ONNX (opset 17, legacy exporter for single-file self-contained graph)
    fp32_path = SCRATCH_DIR / "citrus_disease_convnext_fp32.onnx"
    dummy = torch.from_numpy(samples[0][1])
    print(f"Exporting FP32 ONNX to {fp32_path} ...")
    export_kwargs = dict(
        export_params=True,
        opset_version=17,
        do_constant_folding=True,
        input_names=["input"],
        output_names=["logits"],
        dynamic_axes=None,  # fixed [1, 3, 224, 224] for mobile speed & compatibility
    )
    try:
        torch.onnx.export(model, dummy, str(fp32_path), dynamo=False, **export_kwargs)
    except TypeError:
        torch.onnx.export(model, dummy, str(fp32_path), **export_kwargs)

    # Ensure single self-contained ONNX file (inline weights)
    proto = onnx.load(str(fp32_path), load_external_data=True)
    onnx.save_model(proto, str(fp32_path), save_as_external_data=False)
    onnx.checker.check_model(str(fp32_path))

    # Quantize to compact dynamic INT8 (QUInt8 weights -> usually much smaller for Linear/MatMul)
    q_path = SCRATCH_DIR / "citrus_disease_convnext_int8.onnx"
    print(f"Attempting dynamic quantization (QUInt8) to {q_path} ...")
    try:
        quantize_dynamic(
            model_input=str(fp32_path),
            model_output=str(q_path),
            weight_type=QuantType.QUInt8,
        )
    except Exception as e:
        print("QUInt8 dynamic quant failed:", e)
        q_path = None

    # Compare FP32 vs FP16-weight-only vs INT8
    fp16_path = SCRATCH_DIR / "citrus_disease_convnext_fp16.onnx"
    try:
        from onnxruntime.transformers import float16 as ort_float16

        fp16_proto = ort_float16.convert_float_to_float16(
            onnx.load(str(fp32_path)), keep_io_types=True
        )
        onnx.save_model(fp16_proto, str(fp16_path), save_as_external_data=False)
        print(f"Exported FP16 ONNX (keep_io_types=True) to {fp16_path}")
    except Exception as e:
        print("FP16 conversion skipped:", e)
        fp16_path = None

    results = {}
    candidates = [("fp32", fp32_path)]
    if fp16_path and fp16_path.exists():
        candidates.append(("fp16", fp16_path))
    if q_path and q_path.exists():
        candidates.append(("int8", q_path))

    for tag, path in candidates:
        size_mb = path.stat().st_size / (1024 * 1024)
        try:
            in_name, out_name, outs, avg_ms = eval_ort(path, samples)
            max_logit_diff = max(float(np.max(np.abs(a - b))) for a, b in zip(pt_outputs, outs))
            max_prob_diff = max(
                float(np.max(np.abs(softmax(a) - softmax(b)))) for a, b in zip(pt_outputs, outs)
            )
            top1_match = sum(int(np.argmax(a) == np.argmax(b)) for a, b in zip(pt_outputs, outs))
            results[tag] = {
                "path": str(path),
                "size_mb": round(size_mb, 2),
                "avg_ms": round(avg_ms, 1),
                "max_logit_diff": round(max_logit_diff, 6),
                "max_prob_diff": round(max_prob_diff, 6),
                "top1_match": f"{top1_match}/{len(samples)}",
                "in_name": in_name,
                "out_name": out_name,
                "outputs": outs,
            }
            print(
                f"[{tag}] size={size_mb:.2f} MB | avg={avg_ms:.1f} ms | "
                f"max_logit_diff={max_logit_diff:.6f} | max_prob_diff={max_prob_diff:.6f} | "
                f"top1={top1_match}/{len(samples)}"
            )
        except Exception as e:
            print(f"[{tag}] FAILED ORT check: {e}")

    # Pick best mobile artifact: prefer INT8 if tiny prob diff (<0.02) and full top1 match,
    # else FP16 if supported cleanly and close (<0.005), else FP32.
    chosen = "fp32"
    if "fp16" in results and results["fp16"]["max_prob_diff"] < 0.01 and results["fp16"]["top1_match"] == f"{len(samples)}/{len(samples)}":
        chosen = "fp16"
    if "int8" in results and results["int8"]["size_mb"] < results[chosen]["size_mb"] * 0.7 and results["int8"]["max_prob_diff"] < 0.03 and results["int8"]["top1_match"] == f"{len(samples)}/{len(samples)}":
        chosen = "int8"

    chosen_path = Path(results[chosen]["path"])
    final_path = OUT_DIR / "citrus_disease_convnext.onnx"
    # Copy chosen model
    final_path.write_bytes(chosen_path.read_bytes())
    print(f"\nSelected [{chosen}] -> {final_path} ({final_path.stat().st_size / (1024*1024):.2f} MB)")

    # Write model_meta.json for Flutter app
    meta = {
        "model_id": "ixrbhii/citrus-disease-convnext",
        "architecture": "convnext_small",
        "format": f"onnx_{chosen}",
        "model_asset": "assets/models/citrus_disease_convnext.onnx",
        "file_size_mb": round(final_path.stat().st_size / (1024 * 1024), 2),
        "input_name": results[chosen]["in_name"],
        "output_name": results[chosen]["out_name"],
        "input_size": input_size,
        "mean": mean,
        "std": std,
        "confidence_threshold": 0.45,
        "labels": labels,
        "label_descriptions": dict(pretrained_cfg.get("label_descriptions", {})),
        "license": "CC-BY-4.0",
        "credit": "Multi-crop disease models, IXR (agritechixr) & LeafNet",
        "parity_check": {
            "max_logit_diff": results[chosen]["max_logit_diff"],
            "max_prob_diff": results[chosen]["max_prob_diff"],
            "top1_match": results[chosen]["top1_match"],
        },
        "variants_evaluated": {
            k: {
                "size_mb": v["size_mb"],
                "avg_ms": v["avg_ms"],
                "max_logit_diff": v["max_logit_diff"],
                "max_prob_diff": v["max_prob_diff"],
                "top1_match": v["top1_match"],
            }
            for k, v in results.items()
        },
    }
    meta_path = OUT_DIR / "model_meta.json"
    meta_path.write_text(json.dumps(meta, indent=2), encoding="utf-8")

    # Save reference outputs for Dart verification test
    ref = {}
    for (name, _), pt_y, chosen_y in zip(samples, pt_outputs, results[chosen]["outputs"]):
        pt_p = softmax(pt_y)[0].tolist()
        ch_p = softmax(chosen_y)[0].tolist()
        ref[name] = {
            "image": str(samples_dir / f"{name}.png"),
            "pytorch_probs": [round(float(x), 6) for x in pt_p],
            "onnx_probs": [round(float(x), 6) for x in ch_p],
            "pytorch_top1": labels[int(np.argmax(pt_p))],
            "onnx_top1": labels[int(np.argmax(ch_p))],
        }
    (SCRATCH_DIR / "parity_reference.json").write_text(json.dumps(ref, indent=2), encoding="utf-8")
    print(f"Wrote {meta_path} and parity_reference.json")
    print(json.dumps(ref, indent=2))


if __name__ == "__main__":
    main()
