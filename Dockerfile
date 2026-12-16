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

# Layer 3: SDXL Base + IP-Adapter SDXL Plus + ViT-H CLIP Vision
RUN python3 -c "import os, subprocess; \
cdir = '/comfyui' if os.path.isdir('/comfyui/custom_nodes') else '/workspace/ComfyUI'; \
hf = 'https://huggingface.co'; \
files = [ \
    (f'{cdir}/models/checkpoints/sd_xl_base_1.0.safetensors', hf + '/stabilityai/stable-diffusion-xl-base-1.0/resolve/main/sd_xl_base_1.0.safetensors'), \
    (f'{cdir}/models/ipadapter/ip-adapter-plus_sdxl_vit-h.safetensors', hf + '/h94/IP-Adapter/resolve/main/sdxl_models/ip-adapter-plus_sdxl_vit-h.safetensors'), \
    (f'{cdir}/models/clip_vision/CLIP-ViT-H-14-laion2B-s32B-b79K.safetensors', hf + '/h94/IP-Adapter/resolve/main/models/image_encoder/model.safetensors'), \
]; \
[subprocess.run(['wget', '-nv', '-O', dst, url], check=True) for dst, url in files]"


# Layer 4: Automatic Animal Segmentation (ComfyUI-Florence2)
RUN python3 -c "import os, sys, subprocess; \
cdir = '/comfyui' if os.path.isdir('/comfyui/custom_nodes') else '/workspace/ComfyUI'; \
gh = 'https://github.com'; \
subprocess.run(['git', 'clone', '--depth=1', gh + '/kijai/ComfyUI-Florence2.git', f'{cdir}/custom_nodes/ComfyUI-Florence2'], check=True); \
subprocess.run([sys.executable, '-m', 'pip', 'install', '--no-cache-dir', 'timm', 'einops', 'transformers>=4.44.0'], check=True)"
