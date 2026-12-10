"""python -m source_check [--write]: compare the Names and phrases in content/ with the islamicapi.com recordings."""

import sys

from . import main

if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
