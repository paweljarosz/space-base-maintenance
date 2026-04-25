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
  component: "/assets/models/kay/landingpad_small.model"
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
    x: -1.0
    y: 0.08
    z: 0.8
  }
  rotation {
    y: 0.57357645
    w: 0.81915206
  }
}
components {
  id: "cargo"
  component: "/assets/models/kay/cargo_A_packed.model"
  position {
    x: -0.84
    z: -0.78
  }
  rotation {
    y: 0.25881904
    w: 0.9659258
  }
}
