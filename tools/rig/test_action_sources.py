"""Run from project root with python -B tools/rig/test_action_sources.py."""
import json
import unittest
from check_action_sources import SOURCES, verify, verify_web_layers
from reference_evidence import check_bank


class ActionSources(unittest.TestCase):
    def setUp(self):
        self.bank = json.loads(SOURCES.read_text("utf8"))
        self.entry = self.bank["010"]

    def test_binding_only(self):
        verify(self.entry["motion"])
        with self.assertRaisesRegex(ValueError,"不允许重做"):
            verify(self.entry["motion"],new_motion=True)

    def test_missing_source(self):
        with self.assertRaises(FileNotFoundError):
            verify(dict(self.entry["fx"],gif="missing/none.gif"))

    def test_web_timeline_cannot_substitute_another_effect(self):
        fx=self.bank["013"]["implementation"]["fx"]
        verify_web_layers(fx)
        with self.assertRaisesRegex(ValueError,"缺层"):
            verify_web_layers(dict(fx,required=["fx-ward","fx-charge"]))
        with self.assertRaisesRegex(ValueError,"顺序"):
            verify_web_layers(dict(fx,required=["fx-hit","fx-parry"]))

    def test_internal_implementations_cannot_pass_as_references(self):
        for skill in ("013","020","021"):
            impl = self.bank[skill]["implementation"]
            with self.subTest(skill=skill):
                verify_web_layers(impl["fx"])
                for track in ("motion","fx"):
                    with self.assertRaisesRegex(ValueError,"独立原"):
                        verify(impl[track])
                    with self.assertRaises(ValueError):
                        verify(dict(impl[track], source=self.entry["motion"]["source"]))

    def test_missing_segments_block_each_track(self):
        incomplete = {"required":["举盾","卸力"],"segments":[]}
        bank = {"013":{"motion":incomplete,"fx":incomplete}}
        with self.assertRaises(SystemExit) as blocked:
            check_bank(bank, ["013","020"], ["motion","fx"], lambda ref, _: verify(ref))
        for skill in ("013","020"):
            for track in ("motion","fx"):
                self.assertIn(skill+"/"+track+" BLOCK",str(blocked.exception))

    def test_local_recovery_cannot_complete_external_sequence(self):
        ref = self.entry["fx"]
        last = dict(ref,source="Spade.gif",required=["收势","回站"])
        with self.assertRaisesRegex(ValueError,"独立原"):
            verify({"required":["暖光","收势"],"segments":[ref,last]})

    def test_link_or_still_cannot_prove_motion(self):
        ref = self.entry["fx"].copy()
        media = ref.pop("gif")
        for sample in (ref, dict(ref,image=media), dict(ref,gif=media,source="https://example.org/video")):
            with self.assertRaises(ValueError):
                verify(sample)

    def test_phase_gaps(self):
        ref = self.entry["fx"]
        for marks in [{"暖光":0}, {"暖光":0,"上升":16,"持续":6}, {"暖光":0,"上升":6,"持续":999}]:
            with self.assertRaises(ValueError):
                verify(dict(ref,observed=marks))

    def test_missing_form_or_reversed_mapping_blocks_charge(self):
        fx = self.bank["142"]["fx"]
        form = fx["clips"]["form_clip"]
        for change,reason in [({"file":"missing.mp4"},"指定片段缺失"),
                              ({"keys":list(reversed(form["keys"]))},"片段时序")]:
            with self.assertRaisesRegex(ValueError,reason):
                verify(dict(fx,clips={"form_clip":dict(form,**change)}))

    def test_truncated(self):
        with self.assertRaisesRegex(ValueError,"帧数"):
            verify(dict(self.entry["fx"],span=[0,16,18]))

    def test_unrelated_segments_cannot_replace_a_missing_phase(self):
        a=dict(self.entry["fx"],required=["暖光","上升"])
        b=dict(self.entry["fx"],required=["上升","持续"])
        with self.assertRaisesRegex(ValueError,"分段"):
            verify({"required":["暖光","下铲","持续"],"segments":[a,b]})
        with self.assertRaisesRegex(ValueError,"分段"):
            verify({"required":["暖光","持续"],"segments":[b,a]})


if __name__ == "__main__":
    unittest.main()
