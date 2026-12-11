from scripts.validate_seed_data import validate


def test_committed_seed_data_is_valid():
    assert validate() == []
