# lib/

Runtime DLLs that ship with the mod. Both end up next to main.lua in the
game's Mods\MOHABProTube\Scripts\ folder.

  ForceTubeVR_API_x64.dll   ProTube runtime (from Astienth's mod, newest version)
                            SHA-256 1f5acd7e815ad4f6289f254f8452c86732d46baefc5e975b2202d569007c5b75
  protube_wrapper.dll       Lua wrapper - build it in the protube_LUA_wrapper
                            project (out\protube_wrapper.dll) and copy it here

build\deploy.ps1 stops with an error if one of them is missing.
