# Pendiente de revisar con el PC (archivos de 42.22)

Borrador escrito sin el juego delante. Antes de subirlo:

1. **Compatibilidad con los aparatos que usan pilas** (linternas, radios, walkie-talkies, mandos, etc.).
   - Ver cómo 42.22 pone y quita la pila de cada aparato (recetas `craftRecipe`, menús Lua, `DeviceData` en Java).
   - Opción "Poner pila" con la recargable.
   - Al sacarla, devolver la recargable (con su carga y desgaste) y no una `Base.Battery`: apuntar en el aparato
     (modData) que lleva una recargable y sustituir el objeto que crea el juego.
2. **Scripts**: `ItemType`, campos de drainable y tags de `Base.Battery` en 42.22; tags de destornillador y alicates
   y nombres de `ElectronicsScrap` / `ElectricWire` en la receta.
3. **Botín**: nombres de las listas de `ProceduralDistributions`; comprobar que `SandboxVars` ya está cargado en
   `OnPreDistributionMerge` (si no, aplicar el multiplicador de otra forma).
4. **Carga en MP**: que `IsoWorldInventoryObject:transmitCompleteItemToClients()` exista en 42.22 y actualice las
   pilas dentro del cargador para los clientes; `haveElectricity()` / red eléctrica.
5. **Contenedor del cargador**: `AcceptItemFunction` y que el cargador se pueda dejar encima de muebles.
6. Probar en una partida: cargar, sacar una pila llena, desgaste a los 50 ciclos, abrir y cerrar paquetes.
7. **Modelo 3D del cargador en el suelo** (`models_X/WorldItems/RechargeableBatteryCharger.X` + textura): comprobar que
   carga en 42.22, la escala (`scale = 0.01`, el modelo mide 14 x 10 x 3,5 cm) y la orientación de la textura.
8. **Ventana del cargador** (`RechargeableBatteries_UI.lua`): probar la opción "Abrir cargador AA" al hacer clic
   derecho sobre el cargador colocado, que las pilas se metan/saquen con `ISInventoryTransferAction` en MP y que la
   pantalla se actualice cuando el servidor carga las pilas.
