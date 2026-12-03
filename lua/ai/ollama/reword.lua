local common = require('ai.common')
local client = require('ai.ollama.client')

local reword = {}

-- NOTE: the leading/trailing whitespace inside this string is intentional for
-- now (it is part of the payload sent to Ollama); the block is deliberately not
-- re-indented. Deferred to a functional review.
local SYSTEM_MESSAGE = [[ 
    You are a helpful assistant that is in charge of rewording prompts, to infer and enumerate the requirements, constraints, and any other relevant information that will help the model to generate an accurate and complete response.
    Be carefull to not change the global idea of the prompt, but to make it more clear and detailed for an AI model to understand and generate a better response.
    You infer the requirements and constraints from the prompt, and you enumerate them in a clear and structured way.
    You do not try to execute the prompt, you only reword it to make it more clear and detailed.
    ]]

-- Priming conversation that leads the model to reword `prompt`.
local function build_messages(prompt)
  return {
    { role = "system", content = SYSTEM_MESSAGE },
    { role = "user", content = "I need your help to reword a prompt." },
    { role = "assistant", content = "Provide me with the prompt you would like to reword, and I will assist you in elaborating it." },
    { role = "user", content = prompt },
    { role = "assistant", content = "What exactly do you want me to do?" },
    { role = "user", content = "I want you to reword the prompt." }
  }
end

---@param prompt string
---@param opts table plugin options (uses `ollama_host` and `ollama_model`)
---@param callback fun(result: string)
function reword.reword(prompt, opts, callback)
  local host = opts.ollama_host or ''
  local model = opts.ollama_model or ''

  if host == '' or model == '' then
    common.log("Ollama host or model is not configured.")
    callback("# Ollama Error\n\nOllama host or model is not configured. Please set `ollama_host` and `ollama_model` in plugin setup options.")
    return
  end

  local input_size, input_lines = common.calculateInputStats(SYSTEM_MESSAGE, prompt, nil)
  local stats = {
    model = model,
    input_size = input_size,
    input_lines = input_lines,
  }

  common.log("Sending prompt rewording request to Ollama server at " .. client.normalize_host(host) .. "/api/chat")

  client.chat(host, model, build_messages(prompt), function(text, is_error, usage)
    if not is_error and usage then
      common.sendIngestionStats(stats, usage.input_tokens, usage.output_tokens)
    end
    callback(text)
  end)
end

return reword

