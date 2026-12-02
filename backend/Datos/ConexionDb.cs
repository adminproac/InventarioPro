// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Datos/ConexionDb.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: Clase pequena que crea conexiones a SQL Server.
//              Lee la cadena de conexion "InventarioDb" de la configuracion
//              (appsettings.json o la variable de entorno
//              ConnectionStrings__InventarioDb que pone Docker/Kubernetes).
// =============================================================================
using Microsoft.Data.SqlClient;

namespace InventarioPro.Api.Datos;

public class ConexionDb
{
    private readonly string _cadenaConexion;

    // ASP.NET Core nos "inyecta" IConfiguration (inyeccion de dependencias).
    public ConexionDb(IConfiguration configuracion)
    {
        _cadenaConexion = configuracion.GetConnectionString("InventarioDb")
            ?? throw new InvalidOperationException("Falta la cadena de conexion InventarioDb.");
    }

    // Cada peticion abre su propia conexion y la cierra al terminar ("using").
    // SqlClient reutiliza conexiones por debajo (connection pooling), asi que es rapido.
    public SqlConnection Crear() => new SqlConnection(_cadenaConexion);
}
