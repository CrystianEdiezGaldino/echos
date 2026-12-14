"""Monta game/art/models/ari/Ari_gestos.glb: a malha e o esqueleto da Ari com só os clipes de gesto
gerados pelo Higgsfield (Producao/Ari/higgsfield/<clipe>.fbx, no rig mixamo).

Rodar a partir da raiz do projeto:
  blender -b AriMare/Ari.blend --python Producao/scripts/ari_gestos.py -- [--folha] [--so nome1,nome2]

Entrada: Producao/Ari/higgsfield/<clipe>.blend (feitos por ari_higgsfield_clipe.py; o armature
         HF_<clipe> com a ação do clipe no rig mixamo).
Saída:   game/art/models/ari/Ari_gestos.glb (mesma malha, mesmos nós e mesmo caminho do esqueleto
         do Ari.glb, para a biblioteca de animação servir ao AnimationPlayer da Ari).
         Producao/Ari/folha_gestos.png com --folha (3 quadros por clipe).

O AriMare/Ari.blend é só lido: as trilhas Idle, Walk e Run saem do arquivo gravado em memória
e o blend não é salvo. A transferência segue ari_tripo_clipes.py: rotação global de cada osso em
relação ao repouso, deslocamento de raiz tirado (horizontal sempre; vertical nos clipes "achatar")
e deriva de giro desfeita, porque é o servidor quem move a personagem.
"""
import math
import os
import subprocess
import sys

if "--compor" not in sys.argv:
    import bpy
    from mathutils import Quaternion, Vector

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PASTA_CLIPES = os.path.join(RAIZ, "Producao", "Ari", "higgsfield")
SAIDA_GLB = os.path.join(RAIZ, "game", "art", "models", "ari", "Ari_gestos.glb")
FOLHA = os.path.join(RAIZ, "Producao", "Ari", "folha_gestos.png")
QUADROS_FOLHA = os.path.join(RAIZ, "Producao", "Ari", "folha_gestos_quadros")
FPS = 30  # taxa da saída (igual à do Ari.glb)
FPS_FONTE = 20  # taxa dos clipes do Higgsfield (ardy-core-h8: 40 frames = 2,0 s; 64 = 3,2 s)
HIPS = "mixamorig:Hips"
ARMATURA = "Armature"
LACO_MISTURA = 0.25  # fração final do laço que se funde de volta ao primeiro quadro

# nome: (laço, altura do quadril: "manter" ou "achatar")
# Duração vem do próprio clipe (frames do FBX / FPS_FONTE). Todos têm recorte inteiro.
CLIPES = {
    "gesto_soltar_mascara": (False, "manter"),
    "gesto_limpar_cinza": (False, "manter"),
    "gesto_tocar_sino": (False, "manter"),
    "gesto_pegar_concha": (False, "manter"),
    "gesto_entregar_concha": (False, "manter"),
    "gesto_gravar_eco": (False, "manter"),
    "gesto_olhar_horizonte": (False, "manter"),
    "gesto_segurar_alavanca": (False, "manter"),
    "gesto_aceno": (False, "manter"),
    "mov_subir_rede": (True, "achatar"),
    "mov_pulo_curto": (False, "achatar"),
    "mov_balanco_corda": (True, "manter"),
}


def args() -> dict:
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    so = set(a[a.index("--so") + 1].split(",")) if "--so" in a else None
    return {"folha": "--folha" in a, "so": so, "quadros": 3}


def alvo():
    return next(o for o in bpy.data.objects if o.type == "ARMATURE" and o.name == ARMATURA)


def limpar_trilhas_antigas(arm) -> None:
    """Tira Idle, Walk e Run do arquivo em memória (o blend não é salvo)."""
    ad = arm.animation_data
    for t in list(ad.nla_tracks):
        ad.nla_tracks.remove(t)
    ad.action = None
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)


def importar(caminho: str):
    """Anexa o armature e a ação do clipe (.blend do ari_higgsfield_clipe.py) e os põe na cena."""
    with bpy.data.libraries.load(caminho) as (de, para):
        para.objects = list(de.objects)
        para.actions = list(de.actions)
    novos = list(para.objects)
    for o in novos:
        bpy.context.scene.collection.objects.link(o)
    fonte = next(o for o in novos if o.type == "ARMATURE")
    acao = para.actions[0]
    return fonte, novos, acao


def apagar(objs, acao) -> None:
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.actions.remove(acao)


def yaw_de(q: Quaternion) -> float:
    """Direção para onde o quadril aponta no plano (frente do personagem = -Y)."""
    f = q @ Vector((0, -1, 0))
    return math.atan2(f.x, -f.y)


def amostrar(fonte, acao) -> list:
    """Lê cada quadro do clipe do FBX: deltas globais por osso e posição do quadril (mundo)."""
    cena = bpy.context.scene
    fonte.animation_data.action = acao
    ini, fim = acao.frame_range
    mw = fonte.matrix_world
    rest = {pb.name: (mw @ pb.bone.matrix_local).to_quaternion() for pb in fonte.pose.bones}
    quadros = []
    f = ini
    while f <= fim + 1e-4:
        cena.frame_set(int(math.floor(f)), subframe=f - math.floor(f))
        deltas = {pb.name: (mw @ pb.matrix).to_quaternion() @ rest[pb.name].inverted()
                  for pb in fonte.pose.bones}
        quadros.append((deltas, (mw @ fonte.pose.bones[HIPS].head).copy()))
        f += 1.0
    return quadros


def suavizar_q(a: Quaternion, b: Quaternion, t: float) -> Quaternion:
    if a.dot(b) < 0:
        b = -b
    return a.slerp(b, t)


def em_tempo(quadros: list, s: float):
    """Interpola os quadros amostrados em s ∈ [0, 1]."""
    x = s * (len(quadros) - 1)
    i = min(int(x), len(quadros) - 2)
    t = x - i
    d0, p0 = quadros[i]
    d1, p1 = quadros[i + 1]
    return {n: suavizar_q(d0[n], d1[n], t) for n in d0}, p0.lerp(p1, t)


def montar(nome: str, laco: bool, altura: str, arm, quadros: list, duracao_s: float,
           fonte_rest_z: float) -> int:
    n = max(2, round(duracao_s * FPS) + 1)
    amw = arm.matrix_world
    q_obj = amw.to_quaternion()
    escala = (amw @ arm.data.bones[HIPS].head_local).z / fonte_rest_z
    rest_t = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
    d_ini, p_ini = quadros[0]
    d_fim, p_fim = quadros[-1]
    yaw0 = yaw_de(d_ini[HIPS])
    dyaw = (yaw_de(d_fim[HIPS]) - yaw0 + math.pi) % (2 * math.pi) - math.pi
    if laco:
        dyaw = 0.0
    acao = bpy.data.actions.new(nome)
    acao.use_fake_user = True
    arm.animation_data.action = acao
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    anterior = {}
    for k in range(n):
        s = k / (n - 1)
        deltas, pos = em_tempo(quadros, s)
        if laco and s > 1 - LACO_MISTURA:
            w = (s - (1 - LACO_MISTURA)) / LACO_MISTURA
            w = w * w * (3 - 2 * w)
            deltas = {b: suavizar_q(deltas[b], d_ini[b], w) for b in deltas}
            pos = pos.lerp(p_ini, w)
        giro = Quaternion((0, 0, 1), -(yaw0 + dyaw * s))
        tend = p_ini.lerp(p_fim, s) if not laco else p_ini
        rel = pos - tend
        rel = giro @ Vector((rel.x, rel.y, 0.0))
        z = (pos.z - tend.z + p_ini.z) if altura == "achatar" else pos.z
        quadril = Vector((rel.x * escala, rel.y * escala, (z - fonte_rest_z) * escala))
        mundo = {b: giro @ d for b, d in deltas.items()}
        arm_d = {b: q_obj.inverted() @ d @ q_obj for b, d in mundo.items()}
        for pb in arm.pose.bones:
            nb = pb.name
            d = arm_d.get(nb)
            if d is None:
                pb.rotation_quaternion = Quaternion()
                continue
            pai = pb.parent
            while pai is not None and pai.name not in arm_d:
                pai = pai.parent
            dp = arm_d[pai.name] if pai is not None else Quaternion()
            r = rest_t[nb]
            q = r.inverted() @ dp.inverted() @ d @ r
            if nb in anterior and anterior[nb].dot(q) < 0:
                q.negate()
            anterior[nb] = q
            pb.rotation_quaternion = q
            pb.keyframe_insert("rotation_quaternion", frame=k + 1, group=nb)
        hips = arm.pose.bones[HIPS]
        desloc = amw.to_3x3().inverted() @ quadril
        hips.location = rest_t[HIPS].to_matrix().inverted() @ desloc + Vector()
        hips.keyframe_insert("location", frame=k + 1, group=HIPS)
    arm.animation_data.action = None
    trilha = arm.animation_data.nla_tracks.new()
    trilha.name = nome
    trilha.strips.new(nome, 1, acao)
    trilha.mute = True
    return n


def conferir_pes(arm, nome: str, n: int) -> str:
    """Escorregamento: deslocamento horizontal do pé enquanto está no chão."""
    cena = bpy.context.scene
    for t in arm.animation_data.nla_tracks:
        t.mute = t.name != nome
    texto = []
    for lado in ("Left", "Right"):
        pb = arm.pose.bones[f"mixamorig:{lado}Foot"]
        desliza, baixo = 0.0, 9.0
        ant = None
        for f in range(1, n + 1):
            cena.frame_set(f)
            p = arm.matrix_world @ pb.head
            baixo = min(baixo, p.z)
            if ant is not None and p.z < 0.16 and ant.z < 0.16:
                desliza += (Vector((p.x, p.y)) - Vector((ant.x, ant.y))).length
            ant = p
        texto.append(f"{lado[0]} desliza {desliza:.2f} m, pé min z {baixo:.2f}")
    return "; ".join(texto)


def exportar(arm) -> None:
    for t in arm.animation_data.nla_tracks:
        t.mute = False
    arm.animation_data.action = None
    bpy.ops.export_scene.gltf(filepath=SAIDA_GLB, export_animation_mode="NLA_TRACKS",
                              export_force_sampling=True, export_frame_range=False,
                              export_image_format="AUTO")


def render_folha(arm, nomes: list, duracoes: dict, nq: int) -> None:
    """Renderiza 3 quadros (início, meio, fim) de cada clipe; a montagem fica com compor_folha."""
    cena = bpy.context.scene
    cena.render.engine = "BLENDER_WORKBENCH"
    cena.display.shading.light = "STUDIO"
    cena.display.shading.color_type = "TEXTURE"
    cena.render.resolution_x = 220
    cena.render.resolution_y = 260
    cam_d = bpy.data.cameras.new("CamFolha")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = 2.6
    cam = bpy.data.objects.new("CamFolha", cam_d)
    cena.collection.objects.link(cam)
    cam.location = (2.6, -4.6, 1.2)
    cam.rotation_euler = (Vector((0, 0, 0.9)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    cena.camera = cam
    mundo = bpy.data.worlds.new("FundoFolha")
    mundo.color = (0.85, 0.83, 0.8)
    cena.world = mundo
    cena.display.shading.background_type = "WORLD"
    chao = bpy.data.meshes.new("ChaoFolha")
    chao.from_pydata([(-3, -3, 0), (3, -3, 0), (3, 3, 0), (-3, 3, 0)], [], [(0, 1, 2, 3)])
    cena.collection.objects.link(bpy.data.objects.new("ChaoFolha", chao))
    os.makedirs(QUADROS_FOLHA, exist_ok=True)
    linhas = []
    for nome in nomes:
        for t in arm.animation_data.nla_tracks:
            t.mute = t.name != nome
        n = duracoes[nome]
        for i in range(nq):
            f = 1 + round(i * (n - 1) / (nq - 1))
            cena.frame_set(f)
            cena.render.filepath = os.path.join(QUADROS_FOLHA, f"{nome}_{i}.png")
            bpy.ops.render.render(write_still=True)
        linhas.append(f"{nome}\t{(n - 1) / FPS:.2f}\t{nq}")
    with open(os.path.join(QUADROS_FOLHA, "lista.txt"), "w", encoding="utf8") as arq:
        arq.write("\n".join(linhas))
    subprocess.run(["python", "-I", os.path.abspath(__file__), "--compor"], check=True)


def compor_folha() -> None:
    """Fora do Blender (o Python do Blender não tem PIL): junta os quadros numa folha."""
    from PIL import Image, ImageDraw  # noqa: PLC0415

    cel_w, cel_h, rot_w = 220, 260, 150
    with open(os.path.join(QUADROS_FOLHA, "lista.txt"), encoding="utf8") as arq:
        linhas = [x.split("\t") for x in arq.read().splitlines() if x]
    nq = int(linhas[0][2])
    colunas = 2
    altura = (len(linhas) + colunas - 1) // colunas
    larg_bloco = rot_w + cel_w * nq
    folha = Image.new("RGB", (larg_bloco * colunas, cel_h * altura), "white")
    desenho = ImageDraw.Draw(folha)
    for k, (nome, dur, _) in enumerate(linhas):
        x0, y0 = (k // altura) * larg_bloco, (k % altura) * cel_h
        desenho.text((x0 + 6, y0 + cel_h // 2 - 10), f"{nome}\n{dur} s", fill="black")
        for i in range(nq):
            img = Image.open(os.path.join(QUADROS_FOLHA, f"{nome}_{i}.png")).convert("RGB")
            folha.paste(img, (x0 + rot_w + i * cel_w, y0))
        desenho.line([(x0, y0 + cel_h - 1), (x0 + larg_bloco, y0 + cel_h - 1)], fill="gray")
    folha.save(FOLHA)
    print("FOLHA", FOLHA, len(linhas), "clipes")


def main() -> None:
    op = args()
    arm = alvo()
    limpar_trilhas_antigas(arm)
    bpy.context.scene.render.fps = FPS
    feitos, faltam, duracoes = [], [], {}
    for nome, (laco, altura) in CLIPES.items():
        if op["so"] and nome not in op["so"]:
            continue
        caminho = os.path.join(PASTA_CLIPES, nome + ".blend")
        if not os.path.exists(caminho):
            faltam.append(nome)
            continue
        fonte, objs, acao = importar(caminho)
        fonte_rest_z = (fonte.matrix_world @ fonte.data.bones[HIPS].head_local).z
        quadros = amostrar(fonte, acao)
        duracao_s = (acao.frame_range[1] - acao.frame_range[0]) / FPS_FONTE
        apagar(objs, acao)
        duracoes[nome] = montar(nome, laco, altura, arm, quadros, duracao_s, fonte_rest_z)
        feitos.append(nome)
        print("CLIPE", nome, f"{duracao_s:.2f} s", "laco" if laco else "uma vez", altura)
    for nome in feitos:
        print("PES", nome, conferir_pes(arm, nome, duracoes[nome]))
    print("FEITOS", len(feitos), feitos)
    print("FALTAM", faltam)
    exportar(arm)
    if op["folha"]:
        render_folha(arm, feitos, duracoes, op["quadros"])


if "--compor" in sys.argv:
    compor_folha()
else:
    main()
