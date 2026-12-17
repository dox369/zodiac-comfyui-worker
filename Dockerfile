FROM runpod/worker-comfyui:5.10.0-base-cuda12.8.1

# Layer 1: Custom Nodes + Python Dependencies
RUN python3 -c "import os, sys, subprocess; \
cdir = '/comfyui' if os.path.isdir('/comfyui/custom_nodes') else '/workspace/ComfyUI'; \
[os.makedirs(f'{cdir}/models/{d}', exist_ok=True) for d in ['insightface','facerestore_models','upscale_models','checkpoints','ipadapter','clip_vision']]; \
os.makedirs('/root/.insightface/models/buffalo_l', exist_ok=True); \
gh = 'https://github.com'; \
subprocess.run(['git', 'clone', '--depth=1', gh + '/Gourieff/ComfyUI-ReActor.git', f'{cdir}/custom_nodes/ComfyUI-ReActor'], check=True); \
subprocess.run(['comfy-node-install', 'comfyui_ipadapter_plus'], check=True); \
subprocess.run([sys.executable, '-m', 'pip', 'install', '--no-cache-dir', 'insightface', 'onnxruntime-gpu', 'albumentations', 'opencv-python-headless', 'scipy', 'tqdm'], check=True); \
subprocess.run([sys.executable, f'{cdir}/custom_nodes/ComfyUI-ReActor/install.py'], check=False)"

# Layer 2: Face Swap + Upscale Models (~950 MB)
RUN python3 -c "import os, subprocess, zipfile; \
cdir = '/comfyui' if os.path.isdir('/comfyui/custom_nodes') else '/workspace/ComfyUI'; \
gh, hf = 'https://github.com', 'https://huggingface.co'; \
files = [ \
    (f'{cdir}/models/insightface/inswapper_128.onnx', hf + '/ezioruan/inswapper_128.onnx/resolve/main/inswapper_128.onnx'), \
    (f'{cdir}/models/facerestore_models/GFPGANv1.4.pth', gh + '/TencentARC/GFPGAN/releases/download/v1.3.4/GFPGANv1.4.pth'), \
    (f'{cdir}/models/upscale_models/4x-UltraSharp.pth', hf + '/Kim2091/UltraSharp/resolve/main/4x-UltraSharp.pth'), \
    ('/tmp/buffalo_l.zip', gh + '/deepinsight/insightface/releases/download/v0.7/buffalo_l.zip'), \
]; \
[subprocess.run(['wget', '-nv', '-O', dst, url], check=True) for dst, url in files]; \
zipfile.ZipFile('/tmp/buffalo_l.zip').extractall('/root/.insightface/models/buffalo_l'); \
os.remove('/tmp/buffalo_l.zip')"


# Layer 3: Flux.1 Kontext FP8 + Ungated FLUX.1-schnell VAE + Text Encoders
RUN mkdir -p /comfyui/models/diffusion_models /comfyui/models/text_encoders /comfyui/models/vae && \
    wget -qO /comfyui/models/diffusion_models/flux1-dev-kontext_fp8_scaled.safetensors \
      "https://huggingface.co" && \
    wget -qO /comfyui/models/text_encoders/clip_l.safetensors \
      "https://huggingface.co" && \
    wget -qO /comfyui/models/text_encoders/t5xxl_fp8_e4m3fn_scaled.safetensors \
      "https://huggingface.co" && \
    wget -qO /comfyui/models/vae/ae.safetensors \
      "https://huggingface.co"


# Layer 4: Automatic Animal Segmentation (ComfyUI-Florence2)
RUN python3 -c "import os, sys, subprocess; \
cdir = '/comfyui' if os.path.isdir('/comfyui/custom_nodes') else '/workspace/ComfyUI'; \
gh = 'https://github.com'; \
subprocess.run(['git', 'clone', '--depth=1', gh + '/kijai/ComfyUI-Florence2.git', f'{cdir}/custom_nodes/ComfyUI-Florence2'], check=True); \
subprocess.run([sys.executable, '-m', 'pip', 'install', '--no-cache-dir', 'timm', 'einops', 'transformers>=4.44.0'], check=True)"
