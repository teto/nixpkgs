"""Generate shell completions: generate-completions.py <output directory>"""

import asyncio
import sys
from pathlib import Path

import shtab
from mitmproxy import options
from mitmproxy.tools import cmdline
from mitmproxy.tools.console.master import ConsoleMaster
from mitmproxy.tools.dump import DumpMaster
from mitmproxy.tools.web.master import WebMaster

TOOLS = {
    "mitmproxy": (ConsoleMaster, cmdline.mitmproxy),
    "mitmdump": (DumpMaster, cmdline.mitmdump),
    "mitmweb": (WebMaster, cmdline.mitmweb),
}

FILE_OPTIONS = {
    "rfile",
    "scripts",
    "save_stream_file",
    "client_replay",
    "server_replay",
}


async def main(out: Path) -> None:
    for name, (master_cls, make_parser) in TOOLS.items():
        opts = options.Options()
        # Most options are registered by addons, which the master loads.
        master_cls(opts)
        parser = make_parser(opts)
        parser.prog = name
        for action in parser._actions:
            if action.dest in FILE_OPTIONS:
                action.complete = shtab.FILE
        for shell in ("bash", "fish", "zsh"):
            (out / f"{name}.{shell}").write_text(shtab.complete(parser, shell=shell))


asyncio.run(main(Path(sys.argv[1])))
