"""Gera um clipe de movimento no Higgsfield (kimodo, pelo add-on do Blender) e o grava (.blend)
no mesmo esqueleto mixamo que o retarget do Tripo entrega, para o ari_tripo_clipes.py consumir.

Rodar em segundo plano, a partir da raiz do projeto (não mexe na cena aberta do criador):
  blender -b --python Producao/scripts/ari_higgsfield_clipe.py -- <clipe> <duração_s> <semente> "<prompt>"
  blender -b --python Producao/scripts/ari_higgsfield_clipe.py -- <clipe> --npz <arquivo.npz>   (sem gerar)

Saída: Producao/Ari/higgsfield/<clipe>.npz (resultado bruto) e <clipe>.blend (no rig mixamo).
O molde do esqueleto é Producao/Ari/tripo/retarget/vendaval_golpe_1.fbx (a Ari com o rig do Tripo).
"""
import importlib
import os
import shutil
import sys

import bpy

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PASTA = os.path.join(RAIZ, "Producao", "Ari", "higgsfield")
MOLDE = os.path.join(RAIZ, "Producao", "Ari", "tripo", "retarget", "vendaval_golpe_1.fbx")
ADDON = "bl_ext.user_default.higgsfield_blender"
MODELO = "ardy-core-h8"  # passos de 0,4 s: o único que acerta golpes curtos


def gerar(prompt: str, duracao: str, semente: int) -> str:
    """duracao "1.5" = modo único (enhancer); "0.6|0.8|0.6" = tomadas manuais, prompt separado por '|'."""
    sessao = importlib.import_module(ADDON + ".fnf.session")
    jobs = importlib.import_module(ADDON + ".fnf.jobs")
    movimento = importlib.import_module(ADDON + ".features.motion")
    cliente = sessao.get_sdk_client(sessao._active_workspace_id())
    if "|" in duracao:
        params = {
            "prompts": [movimento.normalize_prompt(p) for p in prompt.split("|")],
            "durations": [round(float(d), 2) for d in duracao.split("|")],
            "model_version": MODELO,
            "seed": semente,
        }
    else:
        params = {
            "enhancer": True,
            "prompt": movimento.normalize_prompt(prompt),
            "duration": round(float(duracao), 2),
            "model_version": MODELO,
            "seed": semente,
        }
    valor = jobs._fnf_run_3d_job(cliente, "kimodo", params, lambda msg: print("HF", msg))
    print("HF_JOB", valor["job_id"], "creditos", valor["credits"], "saldo", valor["balance"])
    return valor["path"]


def para_mixamo(npz: str, destino: str) -> None:
    movimento = importlib.import_module(ADDON + ".features.motion")
    retarget = importlib.import_module(ADDON + ".features.retarget")
    # Não usar wm.read_factory_settings: ele zera as preferências, desliga as extensões e
    # o Blender apaga as bibliotecas (wheels) do add-on do Higgsfield da pasta compartilhada.
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    fonte, corpo = movimento.import_motion(npz)
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=MOLDE)
    molde = next(o for o in bpy.data.objects if o not in antes and o.type == "ARMATURE")
    molde.animation_data.action = None
    retarget.retarget(fonte, molde)
    for o in list(bpy.data.objects):
        if o is not molde:
            bpy.data.objects.remove(o, do_unlink=True)
    acao = molde.animation_data.action
    for a in list(bpy.data.actions):
        if a is not acao:
            bpy.data.actions.remove(a)
    cena = bpy.context.scene
    cena.frame_start, cena.frame_end = (int(round(f)) for f in acao.frame_range)
    # .blend e não FBX: a ida e volta pelo FBX perdia as chaves dos braços.
    molde.name = "HF_" + os.path.basename(destino).split(".")[0]
    acao.use_fake_user = True
    bpy.data.libraries.write(destino, {molde, acao}, fake_user=True)
    print("HF_BLEND", destino, acao.frame_range)


def main() -> None:
    # HF_SITE: cópia própria das wheels do add-on (extraídas da pasta wheels/ dele), para não
    # depender da pasta compartilhada que outros Blender com --factory-startup apagam.
    if os.environ.get("HF_SITE"):
        sys.path.insert(0, os.environ["HF_SITE"])
    try:
        importlib.import_module("httpx")
    except ModuleNotFoundError:
        # Outro Blender rodou read_factory_settings e as wheels do add-on sumiram; abrir o
        # Blender de novo (sem esse reset) reinstala. Saída 3 = tentar de novo.
        print("HF_SEM_WHEELS")
        sys.exit(3)
    a = sys.argv[sys.argv.index("--") + 1:]
    nome = a[0]
    os.makedirs(PASTA, exist_ok=True)
    npz = os.path.join(PASTA, nome + ".npz")
    if a[1] == "--npz":
        if os.path.abspath(a[2]) != npz:
            shutil.copyfile(a[2], npz)
    else:
        shutil.copyfile(gerar(a[3], a[1], int(a[2])), npz)
    para_mixamo(npz, os.path.join(PASTA, nome + ".blend"))


main()
