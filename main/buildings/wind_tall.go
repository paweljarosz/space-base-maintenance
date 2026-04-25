components {
  id: "script"
  component: "/main/buildings/building.script"
  properties {
    id: "part_1"
    value: "turbine"
    type: PROPERTY_TYPE_HASH
  }
}
components {
  id: "wind"
  component: "/main/buildings/wind_turbine.script"
}
components {
  id: "turbine"
  component: "/assets/models/kay/windturbine_tall.model"
  position {
    y: 1.02
  }
  rotation {
    y: 0.70710677
    w: 0.70710677
  }
}
