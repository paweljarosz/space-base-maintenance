components {
  id: "script"
  component: "/main/buildings/building.script"
  properties {
    id: "part_1"
    value: "body"
    type: PROPERTY_TYPE_HASH
  }
  properties {
    id: "part_2"
    value: "roof"
    type: PROPERTY_TYPE_HASH
  }
}
components {
  id: "body"
  component: "/assets/models/kay/basemodule_C.model"
}
components {
  id: "roof"
  component: "/assets/models/kay/roofmodule_base.model"
  position {
    y: 1.1
  }
}
