# PaddleOCR CPU table extraction: interpreter wheel gap, oneDNN PIR crash, default-pipeline OOM

Signals, in the order they appear when setting up image→table OCR on this host:

1. `ERROR: No matching distribution found for paddlepaddle` while `python3` is 3.14.
   PyPI `paddlepaddle` 3.3.1 ships cp39–cp313 only; the official CPU index has
   3.4.0 but also stops at cp313. Build the venv with `~/.python/bin/python3.12`
   (or `/usr/bin/python3.13`), never the system 3.14.

2. `NotImplementedError: (Unimplemented) ConvertPirAttribute2RuntimeAttribute
   not support [pir::ArrayAttribute<pir::DoubleAttribute>]` from
   `onednn_instruction.cc` on the first `predict()`, with paddlepaddle 3.3.1 on
   CPU. PaddleX enables MKLDNN on CPU unless told otherwise. Either construct
   the pipeline with `enable_mkldnn=False` (works, ~2x slower) or pin
   `paddlepaddle==3.2.0`, which runs the same PaddleOCR 3.8.0 pipeline with
   MKLDNN (verified).

3. Kernel OOM kill of the python process (RSS ~6.9 GB, `oom-kill` in
   `journalctl -k`) on a 26 GB host with ~8 GB available, running a default
   `PPStructureV3()`. Defaults load the formula model (`PP-FormulaNet_plus-L`,
   702 MB) plus server OCR models. Trim to fit ~2 GB: disable
   formula/seal/chart/region, orientation and unwarping; use
   `PP-OCRv5_mobile_det`/`_rec`; `text_recognition_batch_size=1`.
   Measured: init 2.7 s, predict 11.3 s (1500x900, MKLDNN off, 1.8 GB peak);
   with paddlepaddle 3.2.0 + MKLDNN: predict 5.8 s, 2.1 GB peak.

Other measured facts: venv 1.4 GB; model cache 2.1 GB for the full default set
(~1.4 GB without the formula model); first init downloads models (94 s here).
`pandas.read_html` is not a CSV converter for these tables: it repeats rowspan
and colspan content into every covered cell (a merged title appears in each
row, a merged total in each column). Expand the grid manually from
`pred_html`/`openpyxl` merged ranges.

Command that worked:

    uv venv --python 3.12 .venv
    uv pip install --python .venv/bin/python \
      --index-url https://pypi.tuna.tsinghua.edu.cn/simple \
      "paddlepaddle==3.2.0" "paddleocr[doc-parser]==3.8.0"

Direct PyPI downloads were ~31 KB/s from this host; the Tsinghua mirror was
~43 MB/s. `lxml` and `openpyxl` already come in via `paddlex[ocr]`; pandas is
not needed for a hand-rolled grid-to-CSV step.
