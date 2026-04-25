components {
  id: "script"
  component: "/main/buildings/building.script"
  properties {
    id: "part_1"
    value: "pad"
    type: PROPERTY_TYPE_HASH
  }
  properties {
    id: "part_2"
    value: "base"
    type: PROPERTY_TYPE_HASH
  }
  properties {
    id: "part_3"
    value: "truck"
    type: PROPERTY_TYPE_HASH
  }
  properties {
    id: "part_4"
    value: "cargo"
    type: PROPERTY_TYPE_HASH
  }
  properties {
    id: "part_5"
    value: ""
    type: PROPERTY_TYPE_HASH
  }
}
components {
  id: "pad"
  component: "/assets/models/kay/landingpad_large.model"
}
components {
  id: "base"
  component: "/assets/models/kay/lander_base.model"
  position {
    y: 0.08
  }
}
components {
  id: "truck"
  component: "/assets/models/kay/spacetruck.model"
  position {
    x: -1.1
    y: 0.08
    z: 1.05
  }
  rotation {
    y: 0.4617486
    w: 0.8870108
  }
}
components {
  id: "cargo"
  component: "/assets/models/kay/cargo_A_packed.model"
  position {
    x: 1.1
    y: 0.01
    z: -1.0
  }
}
