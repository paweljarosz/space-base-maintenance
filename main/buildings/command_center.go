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
    value: "tower"
    type: PROPERTY_TYPE_HASH
  }
  properties {
    id: "part_3"
    value: "lights"
    type: PROPERTY_TYPE_HASH
  }
  properties {
    id: "part_4"
    value: "containers"
    type: PROPERTY_TYPE_HASH
  }
  properties {
    id: "part_5"
    value: "depot"
    type: PROPERTY_TYPE_HASH
  }
}
components {
  id: "base"
  component: "/assets/models/kay/basemodule_D.model"
}
components {
  id: "tower"
  component: "/assets/models/kay/structure_tall.model"
  position {
    y: 1.02
  }
}
components {
  id: "lights"
  component: "/assets/models/kay/lights.model"
  position {
    y: 1.0
  }
}
components {
  id: "containers"
  component: "/assets/models/kay/containers_C.model"
  position {
    x: 1.0
    z: -0.9
  }
  rotation {
    y: 0.38268343
    w: 0.9238795
  }
}
components {
  id: "depot"
  component: "/assets/models/kay/cargodepot_A.model"
  position {
    z: 2.2
  }
}
components {
  id: "truck"
  component: "/assets/models/kay/spacetruck_large.model"
  position {
    x: 0.45
    y: 0.22
    z: 2.2
  }
}
components {
  id: "lights2"
  component: "/assets/models/kay/lights.model"
  position {
    y: 3.0
  }
  rotation {
    y: 0.38268343
    w: 0.9238795
  }
}
components {
  id: "lights1"
  component: "/assets/models/kay/lights.model"
  position {
    x: 0.7
    y: 0.1
    z: 2.9
  }
  rotation {
    y: 0.38268343
    w: 0.9238795
  }
}
components {
  id: "base1"
  component: "/assets/models/kay/lander_base.model"
  position {
    x: -2.0
    y: 0.08
  }
}
components {
  id: "cargo"
  component: "/assets/models/kay/cargo_A_packed.model"
  position {
    x: -2.84
    z: -0.78
  }
  rotation {
    y: 0.25881904
    w: 0.9659258
  }
}
components {
  id: "pad"
  component: "/assets/models/kay/landingpad_small.model"
  position {
    x: -2.0
  }
}
components {
  id: "truck1"
  component: "/assets/models/kay/spacetruck.model"
  position {
    x: -3.0
    y: 0.08
    z: 0.8
  }
  rotation {
    y: 0.57357645
    w: 0.81915206
  }
}
