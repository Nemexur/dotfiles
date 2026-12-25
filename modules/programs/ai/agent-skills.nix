{
  inputs,
  lib,
  ...
}: let
  mkSkillFiles = skills:
    lib.mapAttrs' (name: path:
      lib.nameValuePair ".agents/skills/${name}" {
        source = path;
      })
    skills;

  skillName = path:
    builtins.unsafeDiscardStringContext (baseNameOf path);

  findSkills = dir:
    lib.pipe dir [
      lib.filesystem.listFilesRecursive
      (lib.filter (path: baseNameOf path == "SKILL.md"))
      (map dirOf)
      (paths:
        lib.genAttrs' paths (path:
          lib.nameValuePair (skillName path) path))
    ];

  mattpocock-skills = {
    home.file = mkSkillFiles (findSkills (inputs.mattpocock-skills + "/skills"));
  };

  gstack-skills = let
    skills = [
      "autoplan"
      "careful"
      "freeze"
      "gstack-upgrade"
      "office-hours"
      "plan-ceo-review"
      "plan-eng-review"
      "qa"
      "review"
      "ship"
      "unfreeze"
    ];
  in {
    home.file = mkSkillFiles (
      lib.genAttrs' skills (name:
        lib.nameValuePair
        "gstack-${lib.removePrefix "gstack-" name}"
        "${inputs.gstack}/${name}")
    );
  };
in {
  flake.modules.homeManager = {
    inherit mattpocock-skills gstack-skills;

    agent-skills = {
      imports = [mattpocock-skills gstack-skills];
    };
  };
}
