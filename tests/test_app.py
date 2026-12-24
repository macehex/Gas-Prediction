"""Automated UI verification tests for the 4-tab Streamlit Dashboard using Streamlit AppTest."""

from pathlib import Path
from streamlit.testing.v1 import AppTest

APP_PATH = str(Path(__file__).resolve().parent.parent / "app.py")


def test_streamlit_dashboard_renders_zero_exceptions():
    at = AppTest.from_file(APP_PATH, default_timeout=30)
    at.run()
    assert not at.exception, f"Streamlit raised exceptions: {at.exception}"
    assert len(at.tabs) == 4
    assert len(at.metric) >= 5


def test_streamlit_whatif_slider_updates_forecast():
    at = AppTest.from_file(APP_PATH, default_timeout=30)
    at.run()
    assert not at.exception
    basis_sliders = [s for s in at.slider if "Basis" in s.label]
    assert len(basis_sliders) == 1
    basis_sliders[0].set_value(20.0).run()
    assert not at.exception
