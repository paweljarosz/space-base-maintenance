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
}
components {
  id: "base"
  component: "/assets/models/kay/structure_low.model"
}
components {
  id: "roof"
  component: "/assets/models/kay/roofmodule_solarpanels.model"
  position {
    y: 1.02
  }
}
