# Revisado con los archivos de 42.22

Hecho:
- Objetos con los mismos campos que `Base.Battery` (drainable, MetalValue, tags, modelo de suelo de la pila).
- Linternas: receta propia "Poner pila recargable" (como la vanilla InsertBattery, con su OnCreate). La receta
  vanilla "Quitar pila" devuelve la recargable con su carga y desgaste (se vigila ISHandcraftAction.performRecipe).
- Radios, walkie-talkies y TV: ISDeviceBatteryAction (la ranura de pila de la ventana del aparato acepta la recargable;
  al sacarla vuelve la recargable).
- Receta del cargador con tags[base:screwdriver] / tags[base:pliers], ElectronicsScrap y ElectricWire.
- Botín en las listas de 42.22 donde salen pilas (tiendas de electrónica, cajas de pilas, almacenes...).
- Modelo 3D del cargador en metros (como los .X vanilla), escala 1.0.
- Caja de 15 paquetes (Base.RechargeableBatteryCarton): abrir caja / meter 15 paquetes; guarda cada paquete tal cual.

Probar en partida:
1. Poner/quitar la recargable en una linterna y en una radio (que vuelva la recargable, no una pila normal).
2. Cargador en el suelo y encima de un mueble: modelo, ventana "Abrir cargador AA", carga con luz/generador.
3. Desgaste (poner MaxCycles bajo en sandbox para probar rápido), paquetes, cajas de 15 paquetes, botín.
4. Multijugador: que la carga se vea en otros clientes.
