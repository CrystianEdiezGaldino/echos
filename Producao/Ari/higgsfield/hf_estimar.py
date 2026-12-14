"""Só estima o custo de um clipe kimodo (Higgsfield) pelo add-on, sem enviar nada."""
import importlib
s = importlib.import_module("bl_ext.user_default.higgsfield_blender.fnf.session")
ws = s._active_workspace_id()
print("WS", bool(ws))
client = s.get_sdk_client(ws)
params = {"enhancer": True, "prompt": "A martial artist throws a fast slash with the right hand.", "duration": 2.0, "model_version": "ardy-core-h8", "seed": 1}
est = client.jobs.estimate_cost(job_type="kimodo", params=params, timeout=30)
print("CUSTO", est)
try:
    print("SALDO", client.account.get_balance(timeout=30))
except Exception as e:
    print("SALDO_ERRO", type(e).__name__, getattr(e, "status", None))
