// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Program.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: Punto de entrada de la API. Aqui se configura TODO:
//   1. Servicios (controladores, Swagger, CORS, conexion a BD, cliente S3).
//   2. Manejo de errores de SQL Server (mensajes amigables).
//   3. El "pipeline" HTTP (orden en que se procesa cada peticion).
//
// La configuracion se lee de appsettings.json y se puede reemplazar con
// variables de entorno. Ejemplo: S3__Bucket reemplaza a "S3": { "Bucket" }.
// =============================================================================
using Amazon;
using Amazon.Runtime;
using Amazon.S3;
using InventarioPro.Api.Datos;
using Microsoft.Data.SqlClient;

var builder = WebApplication.CreateBuilder(args);

// ---------------------------------------------------------------------------
// 1. SERVICIOS
// ---------------------------------------------------------------------------

// Controladores (las clases en la carpeta Controllers).
builder.Services.AddControllers();

// Swagger: pagina web en /swagger para probar la API sin el frontend.
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

// CORS: permite que el frontend (otro puerto) llame a la API desde el navegador.
var origenes = (builder.Configuration["Cors:Origins"] ?? "http://localhost:4200").Split(',');
builder.Services.AddCors(opciones =>
{
    opciones.AddPolicy("PermitirFrontend", politica =>
        politica.WithOrigins(origenes)
                .AllowAnyHeader()
                .AllowAnyMethod());
});

// ConexionDb: una sola instancia para toda la app (Singleton).
builder.Services.AddSingleton<ConexionDb>();

// Cliente de Amazon S3. Si S3:ServiceUrl tiene valor (Floci en local), se usa esa URL.
// Si esta vacio, se conecta al S3 real de AWS en la region indicada.
var s3 = builder.Configuration.GetSection("S3");
builder.Services.AddSingleton<IAmazonS3>(_ =>
{
    var region = s3["Region"] ?? "us-east-1";
    var config = new AmazonS3Config
    {
        ForcePathStyle = true,            // URL tipo http://host/bucket/archivo (Floci lo necesita)
        AuthenticationRegion = region,
        // Solo calcula checksums cuando S3 los exige (mas compatible con Floci).
        RequestChecksumCalculation = RequestChecksumCalculation.WHEN_REQUIRED,
        ResponseChecksumValidation = ResponseChecksumValidation.WHEN_REQUIRED
    };

    var serviceUrl = s3["ServiceUrl"];
    if (!string.IsNullOrEmpty(serviceUrl))
        config.ServiceURL = serviceUrl;                          // Floci (o cualquier S3 compatible)
    else
        config.RegionEndpoint = RegionEndpoint.GetBySystemName(region); // AWS real

    // Floci acepta cualquier llave ("test"/"test"). En AWS real se usarian
    // credenciales de un rol IAM, nunca escritas en el codigo.
    var credenciales = new BasicAWSCredentials(s3["AccessKey"] ?? "test", s3["SecretKey"] ?? "test");
    return new AmazonS3Client(credenciales, config);
});

var app = builder.Build();

// ---------------------------------------------------------------------------
// 2. MANEJO DE ERRORES DE SQL SERVER
// Los procedimientos lanzan errores de negocio con THROW 50001, 50002, ...
// Aqui los atrapamos y respondemos 400 con un JSON { "mensaje": "..." }.
// ---------------------------------------------------------------------------
app.Use(async (contexto, siguiente) =>
{
    try
    {
        await siguiente();
    }
    catch (SqlException ex) when (ex.Number >= 50000 || ex.Number == 547 || ex.Number == 2627)
    {
        // 547  = violacion de llave foranea (ej. categoria que no existe)
        // 2627 = valor duplicado en una restriccion UNIQUE
        // (547 tambien aparece cuando falla un CHECK, ej. un estado no permitido)
        var mensaje = ex.Number >= 50000
            ? ex.Errors[0].Message
            : "La operacion viola una regla de la base de datos (llave foranea, valor duplicado o valor no permitido).";

        contexto.Response.StatusCode = 400;
        await contexto.Response.WriteAsJsonAsync(new { mensaje });
    }
});

// ---------------------------------------------------------------------------
// 3. PIPELINE HTTP
// ---------------------------------------------------------------------------

// Swagger siempre activo porque es un proyecto de demostracion.
app.UseSwagger();
app.UseSwaggerUI();

app.UseCors("PermitirFrontend");

app.MapControllers();

// Endpoint de salud: Kubernetes lo usa para saber si la API esta viva.
app.MapGet("/api/salud", () => Results.Ok(new { estado = "ok" }));

app.Run();
