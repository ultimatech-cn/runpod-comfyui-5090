# --- 1. 基础镜像和环境设置 ---
FROM runpod/pytorch:1.0.2-cu1281-torch280-ubuntu2404

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ="Etc/UTC"
ENV COMFYUI_PATH=/root/comfy/ComfyUI
ENV VENV_PATH=/venv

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

# --- 4. 安装 ComfyUI 和核心 Python 包 ---
RUN /venv/bin/python -m pip install comfy-cli
RUN comfy --skip-prompt install --nvidia --cuda-version 12.8

# --- 关键修改：明确安装所有handler需要的依赖 ---
RUN /venv/bin/python -m pip install \
    opencv-python \
    imageio-ffmpeg \
    runpod \
    requests \
    websocket-client

# --- 5. 创建所有模型目录 ---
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

# --- 6. 下载所有模型文件 ---
# InsightFace AntelopeV2 models (zip file)
RUN wget -O /tmp/buffalo_l.zip "https://huggingface.co/datasets/Gourieff/ReActor/resolve/main/models/buffalo_l.zip" && \
    unzip -q /tmp/buffalo_l.zip -d $COMFYUI_PATH/models/insightface/models/ && \
    rm /tmp/buffalo_l.zip

# Checkpoint models
RUN wget -O $COMFYUI_PATH/models/checkpoints/SDXL/ultraRealisticByStable_v20FP16.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/SDXL/ultraRealisticByStable_v20FP16.safetensors"
# RUN wget -O $COMFYUI_PATH/models/checkpoints/Wan2.2/wan2.2-i2v-rapid-aio-v10-nsfw.safetensors "https://huggingface.co/Phr00t/WAN2.2-14B-Rapid-AllInOne/resolve/main/v10/wan2.2-i2v-rapid-aio-v10-nsfw.safetensors"

# Clip vision models
RUN wget -O $COMFYUI_PATH/models/clip_vision/wan/clip_vision_h.safetensors "https://huggingface.co/Comfy-Org/Wan_2.1_ComfyUI_repackaged/resolve/main/split_files/clip_vision/clip_vision_h.safetensors"

# PuLID models
RUN wget -O $COMFYUI_PATH/models/pulid/ip-adapter_pulid_sdxl_fp16.safetensors "https://huggingface.co/huchenlei/ipadapter_pulid/resolve/main/ip-adapter_pulid_sdxl_fp16.safetensors"

# InsightFace models
RUN wget -O $COMFYUI_PATH/models/insightface/inswapper_128.onnx "https://huggingface.co/datasets/Gourieff/ReActor/resolve/main/models/inswapper_128.onnx"

# Reswapper models
RUN wget -O $COMFYUI_PATH/models/reswapper/reswapper_128.onnx "https://huggingface.co/datasets/Gourieff/ReActor/resolve/main/models/reswapper_128.onnx"

# Hyperswap models
RUN wget -O $COMFYUI_PATH/models/hyperswap/hyperswap_1a_256.onnx "https://huggingface.co/facefusion/models-3.3.0/resolve/main/hyperswap_1a_256.onnx"
RUN wget -O $COMFYUI_PATH/models/hyperswap/hyperswap_1b_256.onnx "https://huggingface.co/facefusion/models-3.3.0/resolve/main/hyperswap_1b_256.onnx"
RUN wget -O $COMFYUI_PATH/models/hyperswap/hyperswap_1c_256.onnx "https://huggingface.co/facefusion/models-3.3.0/resolve/main/hyperswap_1c_256.onnx"

# Face restore models
RUN wget -O $COMFYUI_PATH/models/facerestore_models/GFPGANv1.4.pth "https://huggingface.co/datasets/Gourieff/ReActor/resolve/main/models/facerestore_models/GFPGANv1.4.pth"
RUN wget -O $COMFYUI_PATH/models/facerestore_models/GPEN-BFR-512.onnx "https://huggingface.co/datasets/Gourieff/ReActor/resolve/main/models/facerestore_models/GPEN-BFR-512.onnx"

# SDXL LoRA models
RUN wget -O $COMFYUI_PATH/models/loras/SDXL/subtle-analsex-xl3.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/SDXL/subtle-analsex-xl3.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/SDXL/LCMV2-PONYplus-PAseer.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/SDXL/LCMV2-PONYplus-PAseer.safetensors"

# Wan2.2 LoRA models
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/DR34MJOB_I2V_14b_HighNoise.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/DR34MJOB_I2V_14b_HighNoise.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/DR34MJOB_I2V_14b_LowNoise.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/DR34MJOB_I2V_14b_LowNoise.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/W22_NSFW_Posing_Nude_i2v_HN_v1.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/W22_NSFW_Posing_Nude_i2v_HN_v1.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/W22_NSFW_Posing_Nude_i2v_LN_v1.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/W22_NSFW_Posing_Nude_i2v_LN_v1.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/huge-titfuck-high.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/huge-titfuck-high.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/huge-titfuck-low.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/huge-titfuck-low.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/mql_massage_tits_wan22_i2v_v1_high_noise.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/mql_massage_tits_wan22_i2v_v1_high_noise.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/mql_massage_tits_wan22_i2v_v1_low_noise.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/mql_massage_tits_wan22_i2v_v1_low_noise.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/nsfw_wan_14b_spooning_leg_lifted_sex_position.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/nsfw_wan_14b_spooning_leg_lifted_sex_position.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/pworship_high_noise.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/pworship_high_noise.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/pworship_low_noise.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/pworship_low_noise.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/spanking_for_wan_v1_e128.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/spanking_for_wan_v1_e128.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/sockjob_wan_v1.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/sockjob_wan_v1.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/wan-thiccum-v3.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/wan-thiccum-v3.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/wan2.2-i2v-high-oral-insertion-v1.0.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/wan2.2-i2v-high-oral-insertion-v1.0.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/wan2.2-i2v-low-oral-insertion-v1.0.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/wan2.2-i2v-low-oral-insertion-v1.0.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/wan22-jellyhips-i2v-13epoc-high-k3nk.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/wan22-jellyhips-i2v-13epoc-high-k3nk.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/wan22-jellyhips-i2v-23epoc-low-k3nk.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/wan22-jellyhips-i2v-23epoc-low-k3nk.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/wan_shoejob_footjob_14B_v10_e15.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/wan_shoejob_footjob_14B_v10_e15.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/zurimix-high-i2v.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/zurimix-high-i2v.safetensors"
RUN wget -O $COMFYUI_PATH/models/loras/Wan2.2/zurimix-low-i2v.safetensors "https://huggingface.co/datasets/Robin9527/LoRA/resolve/main/Wan22/zurimix-low-i2v.safetensors"

# --- 7. 安装所有自定义节点 ---
RUN git clone https://github.com/Extraltodeus/ComfyUI-AutomaticCFG.git $COMFYUI_PATH/custom_nodes/ComfyUI-AutomaticCFG && \
    git clone https://github.com/pamparamm/sd-perturbed-attention.git $COMFYUI_PATH/custom_nodes/sd-perturbed-attention && \
    git clone https://github.com/shiimizu/ComfyUI-TiledDiffusion.git $COMFYUI_PATH/custom_nodes/ComfyUI-TiledDiffusion && \
    git clone https://github.com/EllangoK/ComfyUI-post-processing-nodes.git $COMFYUI_PATH/custom_nodes/ComfyUI-post-processing-nodes

# --- 8. 复制脚本并设置权限 ---
# --- 关键修改：不再复制 workflow_api.json ---
COPY src/start.sh /root/start.sh
COPY src/rp_handler.py /root/rp_handler.py
COPY src/ComfyUI_API_Wrapper.py /root/ComfyUI_API_Wrapper.py

RUN chmod +x /root/start.sh

# --- 9. 定义容器启动命令 ---
CMD ["/root/start.sh"]
