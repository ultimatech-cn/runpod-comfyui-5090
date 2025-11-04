# --- 1. 基础镜像和环境设置 ---
FROM runpod/pytorch:1.0.2-cu1281-torch280-ubuntu2404

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ="Etc/UTC"
ENV COMFYUI_PATH=/root/comfy/ComfyUI
ENV VENV_PATH=/venv
# 禁用 ReActor 的 NSFW 检测
ENV REACTOR_DISABLE_NSFW_CHECK=true

# --- 2. 安装系统依赖和 Python（如果未安装） ---
RUN apt-get update && apt-get install -y \
    curl \
    git \
    ffmpeg \
    wget \
    unzip \
    python3 \
    python3-pip \
    python3-venv \
    && ln -sf /usr/bin/python3 /usr/bin/python \
    && apt-get autoremove -y && apt-get clean -y && rm -rf /var/lib/apt/lists/*

# --- 3. 设置 Python 虚拟环境 (VENV) ---
RUN python -m venv $VENV_PATH
ENV PATH="$VENV_PATH/bin:$PATH"
RUN /venv/bin/python -m pip install --upgrade pip

# --- 4. 手动安装 ComfyUI ---
RUN mkdir -p /root/comfy && \
    cd /root/comfy && \
    git clone --depth 1 https://github.com/comfyanonymous/ComfyUI.git ComfyUI

# --- 5. 安装 ComfyUI 和 handler 所需的 Python 依赖 ---
# 注意：基础镜像已包含 PyTorch 和 CUDA 12.8.1，无需重新安装
RUN /venv/bin/python -m pip install --no-cache-dir \
    opencv-python \
    imageio-ffmpeg \
    runpod \
    requests \
    websocket-client && \
    cd $COMFYUI_PATH && \
    /venv/bin/python -m pip install --no-cache-dir -r requirements.txt && \
    /venv/bin/python -m pip cache purge

# --- 6. 创建所有模型目录 ---
RUN mkdir -p \
    $COMFYUI_PATH/models/checkpoints/SDXL \
    $COMFYUI_PATH/models/checkpoints/Wan2.2 \
    $COMFYUI_PATH/models/clip_vision/wan \
    $COMFYUI_PATH/models/pulid \
    $COMFYUI_PATH/models/insightface \
    $COMFYUI_PATH/models/insightface/models/antelopev2 \
    $COMFYUI_PATH/models/reswapper \
    $COMFYUI_PATH/models/hyperswap \
    $COMFYUI_PATH/models/facerestore_models \
    $COMFYUI_PATH/models/upscale_models \
    $COMFYUI_PATH/models/loras/SDXL \
    $COMFYUI_PATH/models/loras/Wan2.2

# --- 7. 下载核心模型文件（第1层：基础模型） ---
RUN wget -O $COMFYUI_PATH/models/checkpoints/SDXL/ultraRealisticByStable_v20FP16.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/SDXL/ultraRealisticByStable_v20FP16.safetensors" && \
    wget -O $COMFYUI_PATH/models/clip_vision/wan/clip_vision_h.safetensors "https://huggingface.co/Comfy-Org/Wan_2.1_ComfyUI_repackaged/resolve/main/split_files/clip_vision/clip_vision_h.safetensors" && \
    wget -O $COMFYUI_PATH/models/pulid/ip-adapter_pulid_sdxl_fp16.safetensors "https://huggingface.co/huchenlei/ipadapter_pulid/resolve/main/ip-adapter_pulid_sdxl_fp16.safetensors"

# --- 8. 下载Wan2.2大型模型文件（第2层：单独下载大型checkpoint） ---
RUN wget -O $COMFYUI_PATH/models/checkpoints/Wan2.2/wan2.2-i2v-rapid-aio-v10-nsfw.safetensors "https://huggingface.co/Phr00t/WAN2.2-14B-Rapid-AllInOne/resolve/main/v10/wan2.2-i2v-rapid-aio-v10-nsfw.safetensors"

# --- 9. 下载工具模型文件（第3层：人脸处理工具） ---
RUN wget -O /tmp/buffalo_l.zip "https://huggingface.co/datasets/Gourieff/ReActor/resolve/main/models/buffalo_l.zip" && \
    unzip -q /tmp/buffalo_l.zip -d $COMFYUI_PATH/models/insightface/models/ && \
    rm /tmp/buffalo_l.zip && \
    wget -O $COMFYUI_PATH/models/insightface/inswapper_128.onnx "https://huggingface.co/datasets/Gourieff/ReActor/resolve/main/models/inswapper_128.onnx" && \
    wget -O $COMFYUI_PATH/models/reswapper/reswapper_128.onnx "https://huggingface.co/datasets/Gourieff/ReActor/resolve/main/models/reswapper_128.onnx" && \
    wget -O $COMFYUI_PATH/models/hyperswap/hyperswap_1a_256.onnx "https://huggingface.co/facefusion/models-3.3.0/resolve/main/hyperswap_1a_256.onnx" && \
    wget -O $COMFYUI_PATH/models/hyperswap/hyperswap_1b_256.onnx "https://huggingface.co/facefusion/models-3.3.0/resolve/main/hyperswap_1b_256.onnx" && \
    wget -O $COMFYUI_PATH/models/hyperswap/hyperswap_1c_256.onnx "https://huggingface.co/facefusion/models-3.3.0/resolve/main/hyperswap_1c_256.onnx" && \
    wget -O $COMFYUI_PATH/models/facerestore_models/GFPGANv1.4.pth "https://huggingface.co/datasets/Gourieff/ReActor/resolve/main/models/facerestore_models/GFPGANv1.4.pth" && \
    wget -O $COMFYUI_PATH/models/facerestore_models/GPEN-BFR-512.onnx "https://huggingface.co/datasets/Gourieff/ReActor/resolve/main/models/facerestore_models/GPEN-BFR-512.onnx" && \
    rm -rf /tmp/*

# --- 10. 下载LoRA模型文件（第4层：LoRA模型） ---
RUN wget -O $COMFYUI_PATH/models/loras/SDXL/subtle-analsex-xl3.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/SDXL/subtle-analsex-xl3.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/SDXL/LCMV2-PONYplus-PAseer.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/SDXL/LCMV2-PONYplus-PAseer.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/DR34MJOB_I2V_14b_HighNoise.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/DR34MJOB_I2V_14b_HighNoise.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/DR34MJOB_I2V_14b_LowNoise.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/DR34MJOB_I2V_14b_LowNoise.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/W22_NSFW_Posing_Nude_i2v_HN_v1.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/W22_NSFW_Posing_Nude_i2v_HN_v1.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/W22_NSFW_Posing_Nude_i2v_LN_v1.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/W22_NSFW_Posing_Nude_i2v_LN_v1.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/huge-titfuck-high.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/huge-titfuck-high.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/huge-titfuck-low.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/huge-titfuck-low.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/mql_massage_tits_wan22_i2v_v1_high_noise.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/mql_massage_tits_wan22_i2v_v1_high_noise.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/mql_massage_tits_wan22_i2v_v1_low_noise.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/mql_massage_tits_wan22_i2v_v1_low_noise.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/nsfw_wan_14b_spooning_leg_lifted_sex_position.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/nsfw_wan_14b_spooning_leg_lifted_sex_position.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/pworship_high_noise.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/pworship_high_noise.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/pworship_low_noise.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/pworship_low_noise.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/spanking_for_wan_v1_e128.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/spanking_for_wan_v1_e128.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/sockjob_wan_v1.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/sockjob_wan_v1.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/wan-thiccum-v3.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/wan-thiccum-v3.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/wan2.2-i2v-high-oral-insertion-v1.0.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/wan2.2-i2v-high-oral-insertion-v1.0.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/wan2.2-i2v-low-oral-insertion-v1.0.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/wan2.2-i2v-low-oral-insertion-v1.0.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/wan22-jellyhips-i2v-13epoc-high-k3nk.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/wan22-jellyhips-i2v-13epoc-high-k3nk.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/wan22-jellyhips-i2v-23epoc-low-k3nk.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/wan22-jellyhips-i2v-23epoc-low-k3nk.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/wan_shoejob_footjob_14B_v10_e15.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/wan_shoejob_footjob_14B_v10_e15.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/zurimix-high-i2v.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/zurimix-high-i2v.safetensors" && \
    wget -O $COMFYUI_PATH/models/loras/Wan2.2/zurimix-low-i2v.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/zurimix-low-i2v.safetensors"

# --- 11. 安装所有自定义节点 ---
RUN cd $COMFYUI_PATH/custom_nodes && \
    # Install ComfyUI-ReActor
    rm -rf ComfyUI-ReActor && \
    git clone --depth 1 https://github.com/Gourieff/ComfyUI-ReActor.git ComfyUI-ReActor && \
    (cd ComfyUI-ReActor && [ ! -f requirements.txt ] || /venv/bin/python -m pip install --no-cache-dir -r requirements.txt || true) && \
    # 禁用 ReActor NSFW 检测 - 修改配置文件
    (cd ComfyUI-ReActor && \
     if [ -f reactor_nodes.py ]; then \
       sed -i 's/nsfw_check.*=.*True/nsfw_check = False/g' reactor_nodes.py || true; \
       sed -i 's/NSFW_CHECK.*=.*True/NSFW_CHECK = False/g' reactor_nodes.py || true; \
     fi) && \
    \
    # Install rgthree-comfy
    rm -rf rgthree-comfy && \
    git clone --depth 1 https://github.com/rgthree/rgthree-comfy.git rgthree-comfy && \
    (cd rgthree-comfy && [ ! -f requirements.txt ] || /venv/bin/python -m pip install --no-cache-dir -r requirements.txt || true) && \
    \
    # Install ComfyUI-Manager
    rm -rf ComfyUI-Manager && \
    git clone --depth 1 https://github.com/Comfy-Org/ComfyUI-Manager.git ComfyUI-Manager && \
    (cd ComfyUI-Manager && [ ! -f requirements.txt ] || /venv/bin/python -m pip install --no-cache-dir -r requirements.txt || true) && \
    \
    # Install was-node-suite-comfyui
    rm -rf was-node-suite-comfyui && \
    git clone --depth 1 https://github.com/WASasquatch/was-node-suite-comfyui.git was-node-suite-comfyui && \
    (cd was-node-suite-comfyui && [ ! -f requirements.txt ] || /venv/bin/python -m pip install --no-cache-dir -r requirements.txt || true) && \
    \
    # Install ComfyUI-Crystools
    rm -rf ComfyUI-Crystools && \
    (git clone --depth 1 https://github.com/crystian/ComfyUI-Crystools.git ComfyUI-Crystools || \
     (sleep 2 && git clone --depth 1 https://github.com/crystian/ComfyUI-Crystools.git ComfyUI-Crystools)) && \
    (cd ComfyUI-Crystools && [ ! -f requirements.txt ] || /venv/bin/python -m pip install --no-cache-dir -r requirements.txt || true) && \
    \
    # Install ComfyUI-KJNodes
    rm -rf comfyui-kjnodes && \
    git clone --depth 1 https://github.com/kijai/ComfyUI-KJNodes.git comfyui-kjnodes && \
    (cd comfyui-kjnodes && [ ! -f requirements.txt ] || /venv/bin/python -m pip install --no-cache-dir -r requirements.txt || true) && \
    \
    # Install ComfyUI-VideoHelperSuite
    rm -rf comfyui-videohelpersuite && \
    git clone --depth 1 https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite.git comfyui-videohelpersuite && \
    (cd comfyui-videohelpersuite && [ ! -f requirements.txt ] || /venv/bin/python -m pip install --no-cache-dir -r requirements.txt || true) && \
    \
    # Install PuLID_ComfyUI
    rm -rf PuLID_ComfyUI && \
    git clone --depth 1 https://github.com/cubiq/PuLID_ComfyUI.git PuLID_ComfyUI && \
    (cd PuLID_ComfyUI && \
     ([ ! -f requirements.txt ] || /venv/bin/python -m pip install --no-cache-dir -r requirements.txt || true) && \
     /venv/bin/python -m pip install --no-cache-dir facexlib || true) && \
    /venv/bin/python -m pip cache purge && \
    rm -rf /root/.cache/pip

# --- 12. 复制脚本并设置权限 ---
# --- 关键修改：不再复制 workflow_api.json ---
COPY src/start.sh /root/start.sh
COPY src/rp_handler.py /root/rp_handler.py
COPY src/ComfyUI_API_Wrapper.py /root/ComfyUI_API_Wrapper.py

RUN chmod +x /root/start.sh

# --- 13. 定义容器启动命令 ---
CMD ["/root/start.sh"]
