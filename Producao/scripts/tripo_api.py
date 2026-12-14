"""Cliente mínimo da API do Tripo (saldo da API, separado dos créditos do Tripo Studio).

A chave fica fora do projeto, em ~/Documents/tripo.txt (ou no caminho de TRIPO_KEY_FILE),
e nunca é impressa.

Uso:
  python tripo_api.py saldo
  python tripo_api.py gerar <lote.json> <pasta_saida> --teto 5.00
  python tripo_api.py acompanhar <pasta_saida>

lote.json: lista de {"id": "nome_arquivo", "prompt": "...", "face_limit": 3000} (quads do P2).
`gerar` recusa o lote se o custo previsto passar do teto (em US$) ou do saldo, e grava os
task_id em <pasta_saida>/tarefas.json. `acompanhar` espera cada tarefa e baixa o GLB e a prévia.
"""
from __future__ import annotations

import json
import os
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

BASE = "https://openapi.tripo3d.ai/v3"
MODEL = "P2-20260801"
PRICE_STANDARD_TEXTURE = 1.10      # US$ por texto->3D com textura standard (P2, tabela de 14/12/2026)
POLL_SECONDS = 5
MAX_WAIT_SECONDS = 900
NEGATIVE = "realistic photo, photorealistic, gore, text, logo, base plate, pedestal, ground plane"


def _key() -> str:
    path = Path(os.environ.get("TRIPO_KEY_FILE", Path.home() / "Documents" / "tripo.txt"))
    key = path.read_text(encoding="utf-8").strip()
    if not key:
        raise SystemExit(f"Chave vazia em {path}")
    return key


def _request(method: str, path: str, body: dict | None = None) -> dict:
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(BASE + path, data=data, method=method, headers={
        "Authorization": f"Bearer {_key()}", "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            payload = json.loads(resp.read())
    except urllib.error.HTTPError as err:
        raise SystemExit(f"HTTP {err.code} em {method} {path}: {err.read().decode()[:400]}") from None
    if payload.get("code") != 0:
        raise SystemExit(f"Erro da API em {path}: {payload}")
    return payload["data"]


def balance_usd() -> float:
    return float(_request("GET", "/account/balance")["balance_amount"])


def submit(item: dict) -> str:
    body = {
        "prompt": item["prompt"],
        "negative_prompt": NEGATIVE,
        "model": MODEL,
        "face_limit": int(item.get("face_limit", 3000)),
        "quad": True,
        "texture": True,
        "pbr": False,
        "texture_quality": "standard",
        "export_uv": False,
    }
    return _request("POST", "/generation/text-to-model", body)["task_id"]


def _download(url: str, dest: Path) -> None:
    with urllib.request.urlopen(url, timeout=120) as resp:
        dest.write_bytes(resp.read())


def cmd_gerar(lote: Path, out: Path, teto: float) -> None:
    items = json.loads(lote.read_text(encoding="utf-8"))
    cost = len(items) * PRICE_STANDARD_TEXTURE
    saldo = balance_usd()
    print(f"Lote: {len(items)} modelos, custo previsto US$ {cost:.2f}, saldo US$ {saldo:.2f}, teto US$ {teto:.2f}")
    if cost > teto or cost > saldo:
        raise SystemExit("Recusado: custo previsto passa do teto ou do saldo.")
    out.mkdir(parents=True, exist_ok=True)
    tasks_file = out / "tarefas.json"
    tasks = json.loads(tasks_file.read_text(encoding="utf-8")) if tasks_file.exists() else {}
    for item in items:
        if item["id"] in tasks:
            print("já enviado", item["id"])
            continue
        tasks[item["id"]] = submit(item)
        tasks_file.write_text(json.dumps(tasks, indent=2), encoding="utf-8")
        print("enviado", item["id"])


def _wait(task_id: str) -> dict:
    start = time.time()
    while time.time() - start < MAX_WAIT_SECONDS:
        data = _request("GET", f"/tasks/{task_id}")
        if data["status"] == "success":
            return data
        if data["status"] in ("failed", "cancelled", "banned", "expired"):
            return data
        time.sleep(POLL_SECONDS)
    return {"status": "timeout"}


def cmd_acompanhar(out: Path) -> None:
    tasks = json.loads((out / "tarefas.json").read_text(encoding="utf-8"))
    for name, task_id in tasks.items():
        glb = out / f"{name}.glb"
        if glb.exists() or glb.with_suffix(".fbx").exists():
            print("já baixado", name)
            continue
        data = _wait(task_id)
        if data["status"] != "success":
            print("FALHOU", name, data["status"])
            continue
        _download(data["output"]["model_url"], glb)
        if glb.read_bytes()[:18] == b"Kaydara FBX Binary":     # quad=true sai em FBX
            glb = glb.rename(glb.with_suffix(".fbx"))
        if data["output"].get("rendered_image_url"):
            _download(data["output"]["rendered_image_url"], out / f"{name}_previa.webp")
        print("baixado", name, glb.stat().st_size)
    print(f"Saldo agora: US$ {balance_usd():.2f}")


def main() -> None:
    args = sys.argv[1:]
    if args[:1] == ["saldo"]:
        print(f"Saldo da API: US$ {balance_usd():.2f}")
    elif args[:1] == ["gerar"] and "--teto" in args:
        cmd_gerar(Path(args[1]), Path(args[2]), float(args[args.index("--teto") + 1]))
    elif args[:1] == ["acompanhar"]:
        cmd_acompanhar(Path(args[1]))
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    main()
