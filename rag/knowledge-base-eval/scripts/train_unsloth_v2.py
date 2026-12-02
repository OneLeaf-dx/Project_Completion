"""
==============================================================================
🌿 台灣柑橘病蟲害專用 SLM 第二次微調腳本 (SFT 2.0 Training Script)
==============================================================================
- 適用框架: Unsloth (超高效 LoRA 微調，節省 80% VRAM，加速 2~5 倍)
- 適用環境: Google Colab (免費 T4 GPU) 或 本地 RTX 4060 獨顯 (WSL2 / Linux)
- 訓練資料: data/dataset_unsloth/sft_alpaca.jsonl (21 筆精選防複誦、反幻覺、邊界拒答樣本)
- 輸出目標: GGUF 4-bit 量化模型 (直接供 Ollama 與 Flutter 行動端使用)
==============================================================================
"""

import os
import torch
from datasets import load_dataset

# 1. 關鍵超參數設定
MAX_SEQ_LENGTH = 2048
DTYPE = None # 自動偵測 Float16 或 Bfloat16
LOAD_IN_4BIT = True # 4-bit 量化載入

# 建議基底模型 (二選一):
# 選項 A: "unsloth/Qwen2.5-3B-Instruct-bnb-4bit" (超輕量，最適合手機端端側部署)
# 選項 B: "unsloth/Qwen2.5-7B-Instruct-bnb-4bit" (能力極強，學術評測基準首選)
MODEL_NAME = "unsloth/Qwen2.5-3B-Instruct-bnb-4bit"

def main():
    try:
        from unsloth import FastLanguageModel
        from trl import SFTTrainer
        from transformers import TrainingArguments
    except ImportError:
        print("[!] 尚未安裝 unsloth。請在 GPU 環境中執行以下安裝指令：")
        print('pip install "unsloth[colab-new] @ git+https://github.com/unslothai/unsloth.git" trl peft accelerate bitsandbytes')
        return

    print("=" * 60)
    print(f"🚀 開始載入模型: {MODEL_NAME}")
    print("=" * 60)

    # 2. 載入模型與分詞器
    model, tokenizer = FastLanguageModel.from_pretrained(
        model_name = MODEL_NAME,
        max_seq_length = MAX_SEQ_LENGTH,
        dtype = DTYPE,
        load_in_4bit = LOAD_IN_4BIT,
    )

    # 3. 配置 LoRA 參數 (針對全層 Attention 與 MLP 投影微調)
    model = FastLanguageModel.get_peft_model(
        model,
        r = 16,
        target_modules = ["q_proj", "k_proj", "v_proj", "o_proj",
                          "gate_proj", "up_proj", "down_proj"],
        lora_alpha = 16,
        lora_dropout = 0,
        bias = "none",
        use_gradient_checkpointing = "unsloth",
        random_state = 3407,
    )

    # 4. 載入升級後的 SFT 2.0 訓練集
    script_dir = os.path.dirname(os.path.abspath(__file__))
    dataset_path = os.path.join(script_dir, "..", "data", "dataset_unsloth", "sft_alpaca.jsonl")
    dataset_path = os.path.abspath(dataset_path)
    print(f"\n📂 載入微調數據集: {dataset_path}")
    dataset = load_dataset("json", data_files=dataset_path, split="train")
    print(f"總訓練樣本數: {len(dataset)} 筆")

    # 定義 Alpaca Prompt 模板
    alpaca_prompt = """以下是描述一項任務的說明，以及提供進一步背景資訊的輸入。請撰寫一個適當完成該請求的回覆。

### 指令:
{}

### 輸入:
{}

### 回覆:
{}"""

    def formatting_prompts_func(examples):
        instructions = examples["instruction"]
        inputs       = examples["input"]
        outputs      = examples["output"]
        texts = []
        for instruction, input_text, output in zip(instructions, inputs, outputs):
            text = alpaca_prompt.format(instruction, input_text, output) + tokenizer.eos_token
            texts.append(text)
        return { "text" : texts }

    formatted_dataset = dataset.map(formatting_prompts_func, batched = True)

    # 5. 配置訓練參數
    trainer = SFTTrainer(
        model = model,
        tokenizer = tokenizer,
        train_dataset = formatted_dataset,
        dataset_text_field = "text",
        max_seq_length = MAX_SEQ_LENGTH,
        dataset_num_proc = 2,
        packing = False,
        args = TrainingArguments(
            per_device_train_batch_size = 2,
            gradient_accumulation_steps = 4,
            warmup_steps = 5,
            max_steps = 60, # 21筆資料訓練約 3 個 Epochs
            learning_rate = 2e-4,
            fp16 = not torch.cuda.is_bf16_supported(),
            bf16 = torch.cuda.is_bf16_supported(),
            logging_steps = 1,
            optim = "adamw_8bit",
            weight_decay = 0.01,
            lr_scheduler_type = "linear",
            seed = 3407,
            output_dir = "outputs_citrus_slm_v2",
        ),
    )

    # 6. 開始訓練
    print("\n🔥 開始執行 SFT 2.0 微調訓練...")
    trainer_stats = trainer.train()
    print("✅ 微調訓練完成！")

    # 7. 一鍵匯出為 GGUF (4-bit Q4_K_M) 供 Ollama 與手機 APP 使用
    output_gguf_dir = os.path.join(script_dir, "citrus_slm_v2_gguf")
    os.makedirs(output_gguf_dir, exist_ok=True)
    print(f"\n📦 正在將模型量化匯出為 GGUF (Q4_K_M): {output_gguf_dir}")
    model.save_pretrained_gguf(output_gguf_dir, tokenizer, quantization_method="q4_k_m")

    # 8. 自動生成 Ollama Modelfile
    modelfile_content = f"""FROM ./citrus-slm-v2-q4_k_m.gguf

TEMPLATE \"\"\"{{{{ if .System }}}}<|im_start|>system
{{{{ .System }}}}<|im_end|>
{{{{ end }}}}{{{{ if .Prompt }}}}<|im_start|>user
{{{{ .Prompt }}}}<|im_end|>
{{{{ end }}}}<|im_start|>assistant
{{{{ .Response }}}}<|im_end|>\"\"\"

PARAMETER stop "<|im_start|>"
PARAMETER stop "<|im_end|>"
PARAMETER temperature 0.0
PARAMETER top_p 0.9
"""
    modelfile_path = os.path.join(output_gguf_dir, "Modelfile")
    with open(modelfile_path, "w", encoding="utf-8") as f:
        f.write(modelfile_content)

    print(f"\n🎉 恭喜！GGUF 權重與 Ollama Modelfile 已就緒於: {output_gguf_dir}")
    print("在該目錄下執行以下指令即可直接覆蓋 Ollama 模型：")
    print("👉 ollama create citrus-slm -f Modelfile")

if __name__ == "__main__":
    main()
