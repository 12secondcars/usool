"""python -m copy_prayer_fixtures [--dry-run]: copy Josh's prayer-time recordings for the Swift parity suite."""

import sys

from . import main

if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
