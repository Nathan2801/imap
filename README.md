# imap

Builds an include/import map of your modules/files.

> [!IMPORTANT]
> Currently implemented for lua projects only, plan for more languages in the
future.

## Usage:
```shell
git clone https://github.com/Nathan2801/imap
cd imap
lua5.5 imap.lua ./example # replace with the folder of your project.
```

output: 
```json
{
    "foo.lua": ["bar", "baz"],
    "bar.lua": ["baz"]
}
```

## Requirements:
* Lua 5.5
* GNU utilities
    * cat
    * find
    * stat
    * basename

## Author:
Written by Johnthan G. de Oliveira (**W/O. AI**)
