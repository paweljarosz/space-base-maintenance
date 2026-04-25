components {
  id: "script"
  component: "/main/buildings/building.script"
  properties {
    id: "part_1"
    value: "base"
    type: PROPERTY_TYPE_HASH
  }
  properties {
    id: "part_2"
    value: "processor"
    type: PROPERTY_TYPE_HASH
  }
  properties {
    id: "part_3"
    value: "cargo"
    type: PROPERTY_TYPE_HASH
  }
}
components {
  id: "cargo"
  component: "/assets/models/kay/cargo_B_packed.model"
  position {
    x: -1.0
    z: -0.95
  }
  rotation {
    y: 0.38268343
    w: 0.9238795
  }
}
components {
  id: "processor"
  component: "/assets/models/kay/cargodepot_B.model"
  rotation {
    y: -0.70710677
    w: 0.70710677
  }
}
