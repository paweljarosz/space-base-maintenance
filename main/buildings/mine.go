components {
  id: "script"
  component: "/main/buildings/building.script"
  properties {
    id: "part_1"
    value: "drill"
    type: PROPERTY_TYPE_HASH
  }
  properties {
    id: "part_2"
    value: "cargo"
    type: PROPERTY_TYPE_HASH
  }
  properties {
    id: "part_3"
    value: "containers"
    type: PROPERTY_TYPE_HASH
  }
}
components {
  id: "drill"
  component: "/assets/models/kay/drill_structure.model"
  position {
    y: 0.5
  }
}
components {
  id: "cargo"
  component: "/assets/models/kay/cargo_B_stacked.model"
  position {
    y: 2.0
  }
}
components {
  id: "containers"
  component: "/assets/models/kay/containers_D.model"
  position {
    x: 0.05
    z: 0.6
  }
}
