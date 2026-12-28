# Liveview import boundaries

## Purpose

Keep liveview layer ownership enforceable: UI panels present; session holds facts; pipeline plans/runs — without panels reaching into skill implementations or session/pipeline depending on Qt panels.

## Contracts (`.importlinter`)

Direct edges only (`allow_indirect_imports = True`); `exclude_type_checking_imports = True`.

| Edge | Rule |
|------|------|
| `liveview.ui.panels` ↛ `autosaxs.skill` | Panels use `liveview.services.skill_present` for readout helpers |
| `liveview.session` ↛ `ui.panels` / `ui.widgets` / `guisaxs_skills.ui` | Session may use `QtCore` signals; importlinter cannot forbid `PyQt5.QtWidgets` as an external subpackage |
| `liveview.pipeline` ↛ `ui.panels` | Pipeline does not import panel modules |

## Ownership

| Concern | Owner |
|---------|-------|
| Skill presentation helpers for panels | `liveview.services.skill_present` |
| Skill execution | `SkillRunner` → CLI (not panels) |

## Related

- Both gates run `lint-imports`: `helpers/run_portable_gate.sh`, `helpers/run_tests.sh`
- `guisaxs_skills.ui` has no `__init__.py`; import-linter 2.16+ rejects it as a missing module, 2.15 accepts it
- Architecture plan P4
