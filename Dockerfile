FROM runpod/worker-comfyui:5.10.0-base-cuda12.8.1

RUN python3 -c "import os, sys, subprocess; \
cdir = '/comfyui' if os.path.isdir('/comfyui/custom_nodes') else '/workspace/ComfyUI'; \
[os.makedirs(f'{cdir}/models/{d}', exist_ok=True) for d in ['insightface','facerestore_models','upscale_models']]; \
os.makedirs('/root/.insightface/models', exist_ok=True); \
gh, hf = 'https://github.com', 'https://huggingface.co'; \
repo = f'{cdir}/custom_nodes/ComfyUI-ReActor'; \
subprocess.run(['git', 'clone', '--depth=1', gh + '/Gourieff/ComfyUI-ReActor.git', repo], check=True); \
subprocess.run([sys.executable, '-m', 'pip', 'install', '--no-cache-dir', 'insightface', 'onnxruntime-gpu', 'albumentations', 'opencv-python-headless', 'scipy', 'tqdm'], check=True); \
subprocess.run([sys.executable, f'{repo}/install.py'], check=False); \
files = [ \
    (f'{cdir}/models/insightface/inswapper_128.onnx', hf + '/ezioruan/inswapper_128.onnx/resolve/main/inswapper_128.onnx'), \
    (f'{cdir}/models/facerestore_models/GFPGANv1.4.pth', gh + '/TencentARC/GFPGAN/releases/download/v1.3.4/GFPGANv1.4.pth'), \
    (f'{cdir}/models/upscale_models/4x-UltraSharp.pth', hf + '/Kim2091/UltraSharp/resolve/main/4x-UltraSharp.pth'), \
    ('/tmp/buffalo_l.zip', gh + '/deepinsight/insightface/releases/download/v0.7/buffalo_l.zip'), \
]; \
[subprocess.run(['wget', '-q', '-O', dst, url], check=True) for dst, url in files]; \
subprocess.run(['unzip', '-q', '/tmp/buffalo_l.zip', '-d', '/root/.insightface/models/buffalo_l'], check=True); \
os.remove('/tmp/buffalo_l.zip')"
