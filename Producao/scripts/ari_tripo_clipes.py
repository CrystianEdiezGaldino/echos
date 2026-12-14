"""Junta os clipes de combate (Higgsfield e Tripo) no GLB da Ari, mantendo Idle, Walk e Run.

Rodar a partir da raiz do projeto:
  blender -b AriMare/Ari.blend --python Producao/scripts/ari_tripo_clipes.py -- [--folha] [--so nome1,nome2]
      [--comparar [--com-atual] [--variantes efg]]

Entrada: Producao/Ari/higgsfield/<clipe>.blend (kimodo já no rig mixamo, ver ari_higgsfield_clipe.py)
         Producao/Ari/tripo/retarget/<clipe>.fbx (retarget do Tripo sobre a Ari com rig mixamo).
--comparar põe as duas fontes lado a lado na folha (sem gravar o GLB).
Saída:   game/art/models/ari/Ari.glb (o original fica em Producao/Ari/Ari_original.glb)
         Producao/Ari/folha_clipes.png com --folha.

A transferência usa a rotação global de cada osso em relação ao repouso, então não depende
dos eixos locais escolhidos pelo FBX. O deslocamento de raiz é tirado: a posição horizontal
do quadril volta ao repouso e a deriva de giro (yaw) entre o início e o fim é desfeita,
porque é o servidor quem move a personagem. O AriMare/Ari.blend não é salvo.
"""
import math
import os
import subprocess
import sys

if "--compor" not in sys.argv:
    import bpy
    from mathutils import Quaternion, Vector

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FONTES = {
    "tripo": os.path.join(RAIZ, "Producao", "Ari", "tripo", "retarget"),
    "higgsfield": os.path.join(RAIZ, "Producao", "Ari", "higgsfield"),
}
# Fonte principal: Higgsfield (kimodo). Aqui ficam as exceções: "tripo" (retarget do Tripo) ou
# "hf_b"/"hf_c" (variante do Higgsfield gravada como <clipe>_b.blend etc.). Escolha feita na folha
# de comparação (--comparar), clipe a clipe.
ESCOLHA: dict = {
    "vendaval_golpe_2": "tripo", "vendaval_golpe_3": "tripo", "vendaval_golpe_4": "tripo",
    "vendaval_aereo": "tripo", "vendaval_dash_golpe": "tripo", "vendaval_contra": "tripo",
    "vendaval_conjurar": "hf_b",
    "mare_golpe_1": "tripo", "mare_golpe_3": "hf_b", "mare_conjurar": "hf_c",
    "brasa_golpe_1": "hf_f", "brasa_golpe_2": "hf_i", "brasa_golpe_3": "hf_d",
    "brasa_golpe_4": "hf_b", "brasa_aereo": "hf_b", "brasa_dash_golpe": "hf_g",
    "brasa_contra": "hf_b",
    "rolamento": "hf_d", "dash": "hf_d", "pulo_inicio": "hf_g", "reacao_golpe": "hf_i",
}
# Recorte próprio de uma fonte, quando difere do padrão do clipe (chave "clipe@tripo", "clipe@hf_b"...).
RECORTES: dict = {
    "mare_golpe_3@hf_b": ("pico", 0.25, 0.7),
    "rolamento@hf_b": ("pico", 0.35, 1.3),
    "rolamento@higgsfield": ("pico", 0.35, 1.3),
}
SAIDA_GLB = os.path.join(RAIZ, "game", "art", "models", "ari", "Ari.glb")
FOLHA = os.path.join(RAIZ, "Producao", "Ari", "folha_clipes.png")
QUADROS_FOLHA = os.path.join(RAIZ, "Producao", "Ari", "folha_quadros")
FPS = 30
# Escala usada para converter os segundos de RECORTES em quadros da fonte. Os recortes foram
# afinados olhando a folha com 24 (fps do FBX do Tripo; as ações do Higgsfield têm 20 q/s, então
# lá a janela real fica ~20% maior). Fixo aqui porque o importador FBX troca o fps da cena.
FPS_JANELA = 24
HIPS = "mixamorig:Hips"

# nome: (recorte no clipe do Higgsfield, duração final em s, laço, altura)
#   O recorte tira o começo e o fim parados das tomadas de guarda; o clipe do Tripo entra inteiro.
#   A velocidade sai da duração final (golpes de 0,4 a 0,9 s).
#   altura: "manter" (agachar/pular do próprio clipe, pé mais baixo assentado no chão)
#           "achatar" (tira a deriva vertical entre início e fim)
#           "fixa" (quadril em altura constante: golpes no ar, o servidor faz o arco do pulo)
R = ("pico", 0.35, 0.35)   # golpe: em volta do maior afastamento da guarda
A = ("pico", 0.4, 0.4)     # golpe no ar
CLIPES = {
    "vendaval_golpe_1": (R, 0.55, False, "manter"),
    "vendaval_golpe_2": (R, 0.55, False, "manter"),
    "vendaval_golpe_3": (R, 0.6, False, "manter"),
    "vendaval_golpe_4": (R, 0.85, False, "manter"),
    "vendaval_aereo": (A, 0.6, False, "fixa"),
    "vendaval_dash_golpe": (R, 0.6, False, "manter"),
    "vendaval_contra": (R, 0.6, False, "manter"),
    "vendaval_conjurar": (R, 0.8, False, "manter"),
    "mare_golpe_1": (R, 0.8, False, "manter"),
    "mare_golpe_2": (R, 0.85, False, "manter"),
    "mare_golpe_3": (R, 0.9, False, "manter"),
    "mare_aereo": (A, 0.75, False, "fixa"),
    "mare_dash_golpe": (R, 0.75, False, "manter"),
    "mare_contra": (R, 0.8, False, "manter"),
    "mare_conjurar": (R, 0.9, False, "manter"),
    "brasa_golpe_1": (R, 0.5, False, "manter"),
    "brasa_golpe_2": (R, 0.5, False, "manter"),
    "brasa_golpe_3": (R, 0.6, False, "manter"),
    "brasa_golpe_4": (R, 0.75, False, "manter"),
    "brasa_aereo": (A, 0.6, False, "fixa"),
    "brasa_dash_golpe": (R, 0.6, False, "manter"),
    "brasa_contra": (R, 0.6, False, "manter"),
    "brasa_conjurar": (R, 0.8, False, "manter"),
    "rolamento": (("pico", 0.4, 0.7), 0.7, False, "manter"),
    "dash": (("pico", 0.3, 0.25), 0.4, False, "manter"),
    "pulo_inicio": (("decola", 0.4, 0.05), 0.3, False, "manter"),
    "pulo_ar": (("alto", 0.1, 0.05), 1.0, True, "fixa"),
    "pulo_pouso": (("pousa", 0.05, 0.45), 0.45, False, "manter"),
    "reacao_golpe": (("pico", 0.2, 0.4), 0.5, False, "manter"),
    "guarda": ((0.1, 0.9), 2.0, True, "manter"),
}
CLIPES_TRIPO = {n: ((0.0, 1.0),) + c[1:] for n, c in CLIPES.items()}
LACO_MISTURA = 0.25  # fração final do laço que se funde de volta ao primeiro quadro


def arquivo_fonte(fonte: str, nome: str) -> str:
    ext = ".blend" if fonte == "higgsfield" else ".fbx"
    return os.path.join(FONTES[fonte], nome + ext)


def args() -> dict:
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    so = None
    if "--so" in a:
        so = set(a[a.index("--so") + 1].split(","))
    nq = int(a[a.index("--quadros") + 1]) if "--quadros" in a else 3
    return {"folha": "--folha" in a, "so": so, "sem_glb": "--sem-glb" in a or "--comparar" in a,
            "quadros": nq, "comparar": "--comparar" in a,
            "variantes": a[a.index("--variantes") + 1] if "--variantes" in a else "bcdefghij",
            "atual": "--com-atual" in a}


def alvo():
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE" and o.name == "Armature")
    return arm


def importar(arquivo: str):
    antes = set(bpy.data.objects)
    acoes_antes = set(bpy.data.actions)
    if arquivo.endswith(".blend"):
        with bpy.data.libraries.load(arquivo) as (de, para):
            para.objects = list(de.objects)
            para.actions = list(de.actions)
        for o in para.objects:
            bpy.context.scene.collection.objects.link(o)
    else:
        bpy.ops.import_scene.fbx(filepath=arquivo)
    novos = [o for o in bpy.data.objects if o not in antes]
    fonte = next(o for o in novos if o.type == "ARMATURE")
    acao = next(a for a in bpy.data.actions if a not in acoes_antes)
    return fonte, novos, acao


def apagar(objs, acao) -> None:
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.actions.remove(acao)


def yaw_de(q: Quaternion) -> float:
    """Direção para onde o quadril aponta no plano (frente do personagem = -Y)."""
    f = q @ Vector((0, -1, 0))
    return math.atan2(f.x, -f.y)


PES_FONTE = ("mixamorig:LeftFoot", "mixamorig:RightFoot", "mixamorig:LeftToeBase",
             "mixamorig:RightToeBase")
OSSOS_ATIVIDADE = ("mixamorig:Spine1", "mixamorig:Head", "mixamorig:LeftArm", "mixamorig:LeftForeArm",
                   "mixamorig:RightArm", "mixamorig:RightForeArm", "mixamorig:LeftUpLeg",
                   "mixamorig:LeftLeg", "mixamorig:RightUpLeg", "mixamorig:RightLeg")


def amostrar(fonte, acao, recorte):
    """Lê o clipe quadro a quadro: deltas globais por osso, posição do quadril e altura do pé
    mais baixo. Devolve só a janela pedida (fração fixa ou janela automática, ver janela())."""
    cena = bpy.context.scene
    fonte.animation_data.action = acao
    ini, fim = acao.frame_range
    mw = fonte.matrix_world
    rest = {pb.name: (mw @ pb.bone.matrix_local).to_quaternion() for pb in fonte.pose.bones}
    quadros, pes = [], []
    for f in range(int(ini), int(fim) + 1):
        cena.frame_set(f)
        deltas = {pb.name: (mw @ pb.matrix).to_quaternion() @ rest[pb.name].inverted()
                  for pb in fonte.pose.bones}
        quadros.append((deltas, (mw @ fonte.pose.bones[HIPS].head).copy()))
        pes.append(min((mw @ fonte.pose.bones[n].head).z for n in PES_FONTE
                       if n in fonte.pose.bones))
    i, j = janela(quadros, pes, FPS_JANELA, recorte)
    return quadros[i:j + 1]


def atividade(quadros: list) -> list:
    """Velocidade da pose em cada quadro (giro do corpo todo descontado), suavizada em 5 quadros.
    O golpe é o trecho mais rápido; o afastamento da guarda pega a pose parada depois dele."""
    def rel(d):
        h = d[HIPS].inverted()
        return {n: h @ d[n] for n in OSSOS_ATIVIDADE if n in d}
    poses = [rel(d) for d, _ in quadros]
    vel = [0.0]
    for k in range(1, len(quadros)):
        ang = sum(poses[k - 1][n].rotation_difference(poses[k][n]).angle for n in poses[k])
        vel.append(ang + 4.0 * abs(quadros[k][1].z - quadros[k - 1][1].z))
    return [sum(vel[max(0, k - 2):k + 3]) for k in range(len(vel))]


def janela(quadros: list, pes: list, fps: float, recorte) -> tuple:
    """recorte: (ini, fim) em fração, ou (modo, antes_s, depois_s) com modo
    "pico" (trecho de pose mais rápida), "decola" (pés saem do chão),
    "pousa" (pés voltam ao chão) ou "alto" (pés mais longe do chão)."""
    n = len(quadros)
    if not isinstance(recorte[0], str):
        return int(round((n - 1) * recorte[0])), int(round((n - 1) * recorte[1]))
    modo, antes, depois = recorte
    chao = min(pes)
    no_ar = [z > chao + 0.06 for z in pes]
    if modo == "pico":
        at = atividade(quadros)
        c = max(range(n), key=lambda k: at[k])
    elif modo == "alto":
        c = max(range(n), key=lambda k: pes[k])
    elif modo == "decola":
        c = next((k for k in range(1, n) if no_ar[k] and not no_ar[k - 1]), n // 2)
    else:  # pousa
        c = next((k for k in range(n - 1, 0, -1) if not no_ar[k] and no_ar[k - 1]), n // 2)
    i = max(0, c - int(round(antes * fps)))
    j = min(n - 1, c + int(round(depois * fps)))
    return i, max(j, i + 1)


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


def montar(nome: str, cfg, fonte_rest_z: float, arm, quadros: list):
    _, dur, laco, altura = cfg
    n = max(2, round(dur * FPS) + 1)
    amw = arm.matrix_world
    q_obj = amw.to_quaternion()
    escala = (amw @ arm.data.bones[HIPS].head_local).z / fonte_rest_z
    rest_t = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
    hips_rest = arm.data.bones[HIPS].head_local.copy()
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
        # deriva horizontal e vertical (achatar) tirada em linha reta entre início e fim
        tend = p_ini.lerp(p_fim, s) if not laco else p_ini
        rel = pos - tend
        rel = giro @ Vector((rel.x, rel.y, 0.0))
        if altura == "achatar":
            z = pos.z - tend.z + p_ini.z
        elif altura == "fixa":
            z = fonte_rest_z  # quadril na altura de repouso: o arco do pulo é do servidor
        else:
            z = pos.z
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
    if altura != "fixa":
        assentar(arm, n)
    arm.animation_data.action = None
    trilha = arm.animation_data.nla_tracks.new()
    trilha.name = nome
    trilha.strips.new(nome, 1, acao)
    trilha.mute = True
    return n


PES = ("mixamorig:LeftFoot", "mixamorig:RightFoot", "mixamorig:LeftToeBase", "mixamorig:RightToeBase")


def assentar(arm, n: int) -> None:
    """Desloca o quadril por uma constante para o pé mais baixo do clipe tocar o chão como no repouso
    (o retarget deixa os pés alguns centímetros acima ou abaixo)."""
    cena = bpy.context.scene
    mw = arm.matrix_world
    repouso = {p: (mw @ arm.data.bones[p].head_local).z for p in PES}
    menor = 9.0
    for f in range(1, n + 1):
        cena.frame_set(f)
        for p in PES:
            menor = min(menor, (mw @ arm.pose.bones[p].head).z - repouso[p])
    hips = arm.pose.bones[HIPS]
    corr = arm.data.bones[HIPS].matrix_local.to_quaternion().to_matrix().inverted() @ (
        mw.to_3x3().inverted() @ Vector((0, 0, -menor)))
    for f in range(1, n + 1):
        cena.frame_set(f)
        hips.location = hips.location + corr
        hips.keyframe_insert("location", frame=f, group=HIPS)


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
    colunas = 2 if nq <= 3 else 1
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
    bpy.context.scene.render.fps = FPS
    feitos, faltam, duracoes = [], [], {}
    for nome, cfg in CLIPES.items():
        if op["so"] and nome not in op["so"]:
            continue
        if op["comparar"]:
            pares = [] if op["atual"] else [(f"{nome}@{f}", arquivo_fonte(f, nome)) for f in FONTES]
            if op["atual"]:  # só a escolha em uso, para comparar com as variantes novas
                esc = ESCOLHA.get(nome, "higgsfield")
                pares = [(f"{nome}@{esc}", arquivo_fonte(esc, nome) if esc in FONTES
                          else arquivo_fonte("higgsfield", f"{nome}_{esc[3:]}"))]
            pares += [(f"{nome}@hf_{v}", arquivo_fonte("higgsfield", f"{nome}_{v}")) for v in op["variantes"]
                      if os.path.exists(arquivo_fonte("higgsfield", f"{nome}_{v}"))]
        else:
            esc = ESCOLHA.get(nome, "higgsfield")
            arq = (arquivo_fonte(esc, nome) if esc in FONTES
                   else arquivo_fonte("higgsfield", f"{nome}_{esc[3:]}"))
            pares = [(nome, arq)]
        for rotulo, fbx in pares:  # fbx: arquivo da fonte (.fbx do Tripo ou .blend do Higgsfield)
            chave = rotulo if "@" in rotulo else f"{nome}@{ESCOLHA.get(nome, 'higgsfield')}"
            if not os.path.exists(fbx):
                faltam.append(rotulo)
                continue
            fonte, objs, acao = importar(fbx)
            fonte_rest_z = (fonte.matrix_world @ fonte.data.bones[HIPS].head_local).z
            tipo = "higgsfield" if fbx.endswith(".blend") else "tripo"
            c = cfg if tipo == "higgsfield" else CLIPES_TRIPO[nome]
            quadros = amostrar(fonte, acao, RECORTES.get(chave, c[0]))
            apagar(objs, acao)
            bpy.context.scene.render.fps = FPS  # o importador FBX deixa a cena em 24
            duracoes[rotulo] = montar(rotulo, c, fonte_rest_z, arm, quadros)
            feitos.append(rotulo)
    for nome in feitos:
        print("PES", nome, conferir_pes(arm, nome, duracoes[nome]))
    print("FEITOS", len(feitos), feitos)
    print("FALTAM", faltam)
    bpy.context.scene.render.fps, bpy.context.scene.render.fps_base = FPS, 1.0
    if not op["sem_glb"]:
        exportar(arm)
    if op["folha"]:
        render_folha(arm, feitos, duracoes, op["quadros"])


if "--compor" in sys.argv:
    compor_folha()
else:
    main()
