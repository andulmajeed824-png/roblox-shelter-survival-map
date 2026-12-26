#!/usr/bin/env python3
"""Generate a valid Roblox XML Place (.rbxlx) from the Luau scripts in src/."""

import os
import xml.etree.ElementTree as ET

ROOT_DIR = os.path.dirname(os.path.abspath(__file__))
SRC_DIR = os.path.join(ROOT_DIR, "src")
OUT_FILE = os.path.join(ROOT_DIR, "ShelterSurvivalMap.rbxlx")

_ref_counter = 0


def next_ref() -> str:
    global _ref_counter
    _ref_counter += 1
    return f"RBX{_ref_counter:06X}"


def color3uint8(r: int, g: int, b: int) -> int:
    return (0xFF << 24) | ((r & 0xFF) << 16) | ((g & 0xFF) << 8) | (b & 0xFF)


def cdata(text: str) -> str:
    safe = text.replace("]]>", "]]]]><![CDATA[>")
    return f"<![CDATA[{safe}]]>"


def read_luau(rel_path: str) -> str:
    with open(os.path.join(SRC_DIR, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def make_script_item(class_name: str, name: str, source: str) -> str:
    return f"""    <Item class="{class_name}" referent="{next_ref()}">
      <Properties>
        <string name="Name">{name}</string>
        <ProtectedString name="Source">{cdata(source)}</ProtectedString>
      </Properties>
    </Item>"""


def make_part_item(name: str, pos: tuple, size: tuple, rgb: tuple, material_token: int = 256, anchored: bool = True, can_collide: bool = True) -> str:
    x, y, z = pos
    sx, sy, sz = size
    c32 = color3uint8(*rgb)
    return f"""    <Item class="Part" referent="{next_ref()}">
      <Properties>
        <string name="Name">{name}</string>
        <bool name="Anchored">{"true" if anchored else "false"}</bool>
        <bool name="CanCollide">{"true" if can_collide else "false"}</bool>
        <Color3uint8 name="Color3uint8">{c32}</Color3uint8>
        <token name="Material">{material_token}</token>
        <CoordinateFrame name="CFrame">
          <X>{x}</X><Y>{y}</Y><Z>{z}</Z>
          <R00>1</R00><R01>0</R01><R02>0</R02>
          <R10>0</R10><R11>1</R11><R12>0</R12>
          <R20>0</R20><R21>0</R21><R22>1</R22>
        </CoordinateFrame>
        <Vector3 name="size">
          <X>{sx}</X><Y>{sy}</Y><Z>{sz}</Z>
        </Vector3>
        <token name="TopSurface">0</token>
        <token name="BottomSurface">0</token>
      </Properties>
    </Item>"""


def build():
    game_config_src = read_luau("ReplicatedStorage/GameConfig.luau")
    model_builder_src = read_luau("ServerScriptService/ModelBuilder.luau")
    game_manager_src = read_luau("ServerScriptService/GameManager.server.luau")
    client_controller_src = read_luau("StarterPlayer/StarterPlayerScripts/ClientController.client.luau")

    xml_content = f"""<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
  <External>null</External>
  <External>nil</External>
  <Item class="Workspace" referent="{next_ref()}">
    <Properties>
      <string name="Name">Workspace</string>
      <bool name="StreamingEnabled">false</bool>
    </Properties>
    <Item class="Camera" referent="{next_ref()}">
      <Properties>
        <string name="Name">Camera</string>
        <CoordinateFrame name="CFrame">
          <X>0</X><Y>26</Y><Z>-15</Z>
          <R00>1</R00><R01>0</R01><R02>0</R02>
          <R10>0</R10><R11>0.866</R11><R12>-0.5</R12>
          <R20>0</R20><R21>0.5</R21><R22>0.866</R22>
        </CoordinateFrame>
      </Properties>
    </Item>
    <Item class="Terrain" referent="{next_ref()}">
      <Properties>
        <string name="Name">Terrain</string>
      </Properties>
    </Item>
{make_part_item("Baseplate", (0, -1, 0), (260, 2, 260), (62, 82, 54), material_token=1280)}
{make_part_item("RedSquare", (0, 4, -28), (8, 8, 8), (220, 30, 30), material_token=272)}
    <Item class="SpawnLocation" referent="{next_ref()}">
      <Properties>
        <string name="Name">SpawnLocation</string>
        <bool name="Anchored">true</bool>
        <bool name="CanCollide">true</bool>
        <bool name="Neutral">true</bool>
        <float name="Duration">0</float>
        <Color3uint8 name="Color3uint8">{color3uint8(50, 175, 95)}</Color3uint8>
        <CoordinateFrame name="CFrame">
          <X>0</X><Y>1.25</Y><Z>-49</Z>
          <R00>1</R00><R01>0</R01><R02>0</R02>
          <R10>0</R10><R11>1</R11><R12>0</R12>
          <R20>0</R20><R21>0</R21><R22>1</R22>
        </CoordinateFrame>
        <Vector3 name="size">
          <X>8</X><Y>0.5</Y><Z>8</Z>
        </Vector3>
      </Properties>
    </Item>
  </Item>
  <Item class="Lighting" referent="{next_ref()}">
    <Properties>
      <string name="Name">Lighting</string>
      <float name="ClockTime">17.8</float>
      <float name="Brightness">1.9</float>
      <Color3 name="Ambient">
        <R>0.28</R><G>0.26</G><B>0.32</B>
      </Color3>
      <Color3 name="OutdoorAmbient">
        <R>0.42</R><G>0.36</G><B>0.44</B>
      </Color3>
      <bool name="GlobalShadows">true</bool>
    </Properties>
    <Item class="Atmosphere" referent="{next_ref()}">
      <Properties>
        <string name="Name">Atmosphere</string>
        <float name="Density">0.32</float>
        <float name="Haze">1.6</float>
        <Color3 name="Color">
          <R>0.72</R><G>0.56</G><B>0.48</B>
        </Color3>
      </Properties>
    </Item>
  </Item>
  <Item class="ReplicatedStorage" referent="{next_ref()}">
    <Properties>
      <string name="Name">ReplicatedStorage</string>
    </Properties>
{make_script_item("ModuleScript", "GameConfig", game_config_src)}
  </Item>
  <Item class="ServerScriptService" referent="{next_ref()}">
    <Properties>
      <string name="Name">ServerScriptService</string>
    </Properties>
{make_script_item("ModuleScript", "ModelBuilder", model_builder_src)}
{make_script_item("Script", "GameManager", game_manager_src)}
  </Item>
  <Item class="StarterPlayer" referent="{next_ref()}">
    <Properties>
      <string name="Name">StarterPlayer</string>
    </Properties>
    <Item class="StarterPlayerScripts" referent="{next_ref()}">
      <Properties>
        <string name="Name">StarterPlayerScripts</string>
      </Properties>
{make_script_item("LocalScript", "ClientController", client_controller_src)}
    </Item>
  </Item>
</roblox>
"""

    with open(OUT_FILE, "w", encoding="utf-8") as f:
        f.write(xml_content)

    # Validate well-formed XML
    tree = ET.parse(OUT_FILE)
    root = tree.getroot()
    items = root.findall(".//Item")
    print(f"Generated {OUT_FILE} successfully! Root={root.tag}, Total Items={len(items)}, Size={os.path.getsize(OUT_FILE)} bytes")


if __name__ == "__main__":
    build()
