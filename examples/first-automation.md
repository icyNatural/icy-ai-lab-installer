# First local automation

After installing the full lab, open http://127.0.0.1:5678 and complete n8n setup.
Create a Manual Trigger, connect an HTTP Request node, and set:
- Method: POST
- URL: http://host.docker.internal:11434/api/generate
- Send Body: JSON
- Body: {"model":"qwen3.5:4b","prompt":"Summarize: I learned how local AI works today.","stream":false}

Replace the model name with an installed local model if necessary. Execute manually and inspect the response field. If the request fails, check Ollama connectivity from Docker; do not expose Ollama publicly to fix it. This example needs no external credentials. Do not activate a schedule until the manual run succeeds.
