extends MeshInstance3D
## Malla por chunk a partir de muestras compartidas. Colisión opcional por sector.
@export var collision=false
func build(data:Dictionary)->bool:
 if data.get("protected",false):return false
 var n=int(data.samples);var step=float(data.size)/n
 var heights=data.heights
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for z in range(n):
  for x in range(n):
   for point in [Vector2i(x,z),Vector2i(x,z+1),Vector2i(x+1,z),Vector2i(x+1,z),Vector2i(x,z+1),Vector2i(x+1,z+1)]:
    var value=float(heights[point.y*(n+1)+point.x])
    st.set_color(Color("#467f99") if value<float(data.water_level) else (Color("#abbeb0") if value>8.0 else Color("#63965f")))
    st.add_vertex(Vector3(point.x*step,value,point.y*step))
 st.generate_normals();mesh=st.commit()
 var mat=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;material_override=mat
 position=Vector3(data.coord.x*float(data.size),0,data.coord.y*float(data.size))
 if collision:create_trimesh_collision()
 return true
