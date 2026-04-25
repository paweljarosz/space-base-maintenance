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
    value: "roof"
    type: PROPERTY_TYPE_HASH
  }
  properties {
    id: "part_3"
    value: "lights"
    type: PROPERTY_TYPE_HASH
  }
}
components {
  id: "base"
  component: "/assets/models/kay/basemodule_E.model"
}
components {
  id: "roof"
  component: "/assets/models/kay/roofmodule_base.model"
  position {
    y: 1.02
  }
}
components {
  id: "lights"
  component: "/assets/models/kay/lights.model"
  position {
    y: 1.26
  }
}
