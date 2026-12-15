<div align="center">

<!-- Logo de la empresa: images/logoEmpresa/LogoEmpresa.webp -->
<img align="left" src="images/logoEmpresa/LogoEmpresa.webp" width="90" alt="Logo de la empresa"/>

<!-- Logo de la aplicación: images/logoSerrania/LogoSerrania.webp -->
<img align="right" src="images/logoSerrania/LogoSerrania.webp" width="80" alt="Logo de Serranía Marketplace"/>

<br>

# 🧵 SERRANÍA MARKETPLACE
**ARTESANÍAS · COMERCIO JUSTO · SIERRA NORTE DE PUEBLA**

<br>

<img src="https://img.shields.io/badge/PROYECTO-SERRANÍA_MARKETPLACE-0F3D2E?style=for-the-badge" />

<img src="https://img.shields.io/badge/WEB-NODE_+_EXPRESS-339933?style=for-the-badge&logo=nodedotjs&logoColor=white" />

<img src="https://img.shields.io/badge/PLANTILLAS-EJS-B4CA65?style=for-the-badge&logo=ejs&logoColor=black" />

<img src="https://img.shields.io/badge/BD-MYSQL-4479A1?style=for-the-badge&logo=mysql&logoColor=white" />

<img src="https://img.shields.io/badge/API-FASTAPI-009688?style=for-the-badge&logo=fastapi&logoColor=white" />

<img src="https://img.shields.io/badge/BD-POSTGRESQL-4169E1?style=for-the-badge&logo=postgresql&logoColor=white" />

<img src="https://img.shields.io/badge/BD-MONGODB-47A248?style=for-the-badge&logo=mongodb&logoColor=white" />

<img src="https://img.shields.io/badge/API-GRAPHQL-E10098?style=for-the-badge&logo=graphql&logoColor=white" />

<img src="https://img.shields.io/badge/DEPLOY-DOCKER-2496ED?style=for-the-badge&logo=docker&logoColor=white" />

<img src="https://img.shields.io/badge/CI/CD-GITHUB_ACTIONS-2088FF?style=for-the-badge&logo=githubactions&logoColor=white" />

<br><br>

### 🌿 COMPRA DIRECTA · ORIGEN VERIFICADO · PRECIO JUSTO
</div>

<div align="center">

## 🏔️ BIENVENIDO A SERRANÍA MARKETPLACE
**Un puente digital entre los talleres de la Sierra Norte de Puebla y compradores de todo México.**

</div>



---

<a id="indice"></a>

## 📑 Índice
Selecciona cualquier sección para ir directamente a ella.
1. [Identidad del proyecto](#identidad-del-proyecto)
2. [Descripción general](#descripcion-general)
3. [Problemática](#problematica)
4. [Justificación](#justificacion)
5. [Objetivos](#objetivos)
6. [Público objetivo](#publico-objetivo)
7. [Propuesta de valor](#propuesta-de-valor)
8. [Solución propuesta y funcionamiento](#solucion-propuesta)
9. [Alcance de la primera versión](#alcance)
10. [Arquitectura del sistema](#arquitectura)
11. [Gestión y planificación del proyecto](#gestion-planificacion)
    - [Diagrama de Workflow](#workflow)
    - [Diagrama de Gantt](#gantt)
12. [Tecnologías propuestas](#tecnologias)
13. [Roles de usuario](#roles)
14. [Productos y diseño de interfaces](#productos)
    - [Diagrama General](#DiagramaGeneral)
    - [Sketches](#sketches)
    - [Backups](#backups)
    - [Mockups](#mockups)
    - [Prototipo](#prototipo)
15. [Business Model Canvas](#business-model-canvas)
    - [Presupuesto del proyecto](#presupuesto-proyecto)
16. [Evaluación del proyecto](#evaluacion)
17. [Relación con el ODS 8](#ods-8)
18. [Estado del proyecto](#estado)
19. [Integrantes del equipo](#equipo)

---

<a id="identidad-del-proyecto"></a>

## 🎨 1. Identidad del proyecto
Serranía Marketplace adopta la identidad de la Sierra Norte de Puebla: verdes de bosque, crema cálida, acento dorado y texturas que evocan el trabajo hecho a mano. La marca busca transmitir **origen, confianza, oficio y comercio justo**, sin ocultar el nombre del taller ni la comunidad que da vida a cada pieza.

### Logotipos

| Logo de la empresa | Logo de la aplicación |
|:---:|:---:|
| <img src="images/logoEmpresa/LogoEmpresa.webp" alt="Logo de la empresa" height="150"> | <img src="images/logoSerrania/LogoSerrania.webp" alt="Logo de Serranía Marketplace" height="100"> |



### Paleta de colores
La paleta combina tonos de sierra con un acento dorado que se utiliza en llamadas a la acción y detalles de identidad.

| Color | Muestra | Uso |
|---|---|---|
| Verde bosque | <img src="images/palette/verde-bosque.svg" alt="Verde bosque" width="80" height="26"> | Color principal de marca y encabezados. |
| Verde profundo | <img src="images/palette/verde-profundo.svg" alt="Verde profundo" width="80" height="26"> | Botones principales y enlaces. |
| Dorado sierra | <img src="images/palette/dorado-sierra.svg" alt="Dorado sierra" width="80" height="26"> | Acentos, sellos y llamadas a la acción. |
| Crema cálida | <img src="images/palette/crema-calida.svg" alt="Crema cálida" width="80" height="26"> | Fondos y superficies. |
| Tinta | <img src="images/palette/tinta.svg" alt="Tinta" width="80" height="26"> | Texto principal. |

<img src=images/palette/paletaColores.png>


[Volver al índice](#indice)

---

<a id="descripcion-general"></a>

## 🚀 2. Descripción general
**Serranía Marketplace** es una plataforma de comercio electrónico que conecta a talleres artesanales de la Sierra Norte de Puebla con compradores de todo México. Su propósito es que las piezas se vendan **directamente al taller**, con una comisión transparente, un certificado de autenticidad verificable y una logística que reconozca la dispersión geográfica de las comunidades.

La solución integra cuatro productos principales:

- **Marketplace web público:** catálogo, fichas de producto, perfiles de artesanos, carrito, checkout, seguimiento de pedidos y verificación de autenticidad.

- **Panel del artesano:** administración del taller, publicación de piezas, pedidos, liquidaciones y datos de cobro cifrados.

- **Panel administrativo:** usuarios, verificación de talleres, moderación de productos, pedidos, pagos, logística, bitácora, seguridad, pruebas de usabilidad, liquidaciones y reportes.

- **API híbrida:** servicios en **FastAPI** sobre **PostgreSQL** y **MongoDB**, con un servicio **GraphQL** para reseñas y seguimiento, pensado para integraciones y para la unidad de arquitectura híbrida del proyecto.

La primera versión opera con **pagos en modo sandbox**: no se realizan cargos reales a tarjetas ni cuentas.

[Volver al índice](#indice)

---

<a id="problematica"></a>

## 📌 3. Problemática
Los talleres artesanales de la Sierra Norte de Puebla enfrentan varias dificultades para vender en línea:

- **Dependencia de intermediarios:** el taller suele recibir una parte reducida del precio final y tiene poco control sobre la venta.

- **Poca presencia digital:** muchos talleres no cuentan con catálogo propio, medios de pago ni logística para atender pedidos fuera de su comunidad.

- **Desconfianza del comprador:** existe duda sobre el origen de las piezas, la técnica utilizada y si el precio realmente beneficia a quien las elabora.

- **Costos logísticos altos:** la dispersión de los talleres encarece el envío y complica la entrega de pedidos con varias piezas.

- **Falta de trazabilidad:** no siempre hay un registro claro de pedidos, comisiones, liquidaciones y responsables.

- **Riesgo de apropiación cultural:** sin un certificado que acredite taller, técnica y comunidad de origen, los diseños pueden reproducirse sin reconocimiento.

Serranía propone atender estas necesidades mediante **compra directa, certificados con QR, comisión transparente, logística consolidada y controles de seguridad**. La magnitud de estas necesidades deberá validarse con artesanos y compradores durante las pruebas del proyecto.

[Volver al índice](#indice)

---

<a id="justificacion"></a>

## 💡 4. Justificación
El proyecto busca construir una relación comercial más justa entre quien elabora una pieza y quien la compra. En lugar de competir por precio con productos industrializados, Serranía pone en el centro **la historia, la técnica y la comunidad de origen**.

La propuesta integra tres elementos:

- **Compra directa:** el precio se destina al taller, con una comisión de plataforma explícita y liquidaciones con desglose de bruto, comisión y neto.

- **Autenticidad:** cada pieza publicada puede generar un certificado con código QR que muestra el taller, la técnica, la comunidad y el relato cultural.

- **Logística consciente:** las guías se agrupan por ruta y se consolidan en centros de acopio para reducir costos y emisiones del último kilómetro.

A esto se suman controles de seguridad informática, respaldos cifrados y una bitácora de auditoría que permiten operar con mayor confianza. La tecnología será un medio para fortalecer el comercio local; sus beneficios deberán evaluarse con usuarios reales.

[Volver al índice](#indice)

---

<a id="objetivos"></a>

## 🎯 5. Objetivos
### Objetivo general
Desarrollar un marketplace web que conecte a talleres artesanales de la Sierra Norte de Puebla con compradores de México, mediante un catálogo digital, certificados de autenticidad, pagos protegidos en modo sandbox, logística consolidada y paneles de gestión para artesanos y administradores.

### Objetivos específicos
1. Implementar un catálogo con búsqueda y filtros por categoría, región, precio y ordenamiento.

2. Gestionar cuentas y roles diferenciados para **cliente**, **artesano** y **administrador**.

3. Desarrollar un panel del artesano para publicar, editar, pausar y dar de baja piezas, así como consultar pedidos y liquidaciones.

4. Desarrollar un panel administrativo para usuarios, verificación de talleres, moderación de productos, pedidos, pagos, logística, bitácora, seguridad, usabilidad y reportes.

5. Generar certificados de autenticidad con código QR al publicar una pieza, incluyendo técnica y comunidad de origen.

6. Calcular comisiones y liquidaciones por línea de pedido, con desglose para el taller.

7. Consolidar guías por ruta para reducir costos de envío y emisiones.

8. Implementar carrito, checkout, seguimiento de pedidos y cancelación con reembolso en modo sandbox.

9. Aplicar controles de seguridad: hash de contraseñas con PBKDF2-SHA256, cifrado AES-256-GCM, CSRF, límite de intentos, cabeceras de seguridad, auditoría y respaldos cifrados.

10. Integrar una API híbrida **FastAPI + PostgreSQL + MongoDB** y un servicio **GraphQL** para reseñas y seguimiento.

11. Documentar la propuesta y evaluarla mediante pruebas funcionales, de seguridad y de usabilidad.

[Volver al índice](#indice)

---

<a id="publico-objetivo"></a>

## 👥 6. Público objetivo
| Público | Participación |
|---|---|
| **Artesanos y talleres familiares de la Sierra Norte de Puebla** | Registran su taller, publican piezas, atienden pedidos y reciben liquidaciones. |
| **Compradores de artesanías en México** | Exploran el catálogo, compran directo al taller, siguen su pedido y verifican la autenticidad. |
| **Comunidades y centros de acopio** | Funcionan como punto de recolección y consolidación de guías para reducir costos. |
| **Instituciones y aliados** | Turismo, cultura, universidades y organizaciones locales que pueden difundir o acompañar el proyecto. |
| **Equipo administrativo** | Modera productos, verifica talleres, gestiona pedidos, pagos, logística y reportes. |

La primera versión no contempla una aplicación móvil nativa ni una interfaz específica para turistas internacionales. Los compradores y artesanos son los usuarios directos; las instituciones podrán constituir aliados o clientes si el modelo se consolida.

[Volver al índice](#indice)

---

<a id="propuesta-de-valor"></a>

## ⭐ 7. Propuesta de valor
Serranía Marketplace combina:

- **Compra directa al taller**, sin intermediarios que oculten el origen o reduzcan el ingreso de quien elabora la pieza.

- **Precio justo y comisión transparente**, con un porcentaje configurable (por defecto 8%) y liquidaciones con desglose de bruto, comisión y neto.

- **Certificado de autenticidad con QR**, que vincula cada pieza con su taller, técnica, comunidad y relato cultural.

- **Logística consolidada por ruta**, que agrupa guías y aprovecha centros de acopio para cuidar el costo y las emisiones.

- **Seguridad y trazabilidad**, con roles, bitácora de auditoría, respaldos cifrados y controles de acceso.

- **Identidad local**, con una experiencia visual que evoca la sierra y da protagonismo a los oficios.

La intención es que cada compra fortalezca al taller y que la tecnología acompañe el comercio justo, sin sustituir la relación entre artesano y comprador.

[Volver al índice](#indice)

---

<a id="solucion-propuesta"></a>

## 🏔️ 8. Solución propuesta y funcionamiento
### 🌐 Marketplace web público
La aplicación web, desarrollada con **Node.js, Express, EJS y MySQL**, permite:

- Explorar el catálogo y filtrar por categoría, región, precio y búsqueda.

- Consultar fichas de producto con técnica, materiales, taller y certificado.

- Conocer los talleres y su historia.

- Agregar piezas al carrito y finalizar la compra.

- Elegir dirección y método de pago (tarjeta, SPEI, OXXO o wallet, en sandbox).

- Consultar pedidos, confirmaciones y seguimiento de envío.

- Verificar la autenticidad de una pieza mediante QR o código.

- Leer la guía “Cómo funciona” y las preguntas frecuentes.

### 🧑‍🎨 Panel del artesano
El panel del taller permite:

- Consultar indicadores de ventas, pedidos y liquidaciones.

- Publicar, editar, pausar y dar de baja piezas.

- Subir imágenes en JPG, PNG o WebP con límite de tamaño.

- Actualizar el estado de los artículos del pedido.

- Consultar liquidaciones quincenales y su desglose.

- Editar el perfil del taller, la biografía, el relato cultural y los datos de cobro.

- Mantener la cuenta de cobro cifrada con **AES-256-GCM** y mostrarla enmascarada.

### 🛡️ Panel administrativo
El panel de administración permite:

- Revisar indicadores generales, ventas por mes, categorías y talleres destacados.

- Gestionar usuarios y verificar talleres.

- Moderar productos y su estado de publicación.

- Administrar pedidos, pagos y cancelaciones.

- Consolidar guías por ruta y dar seguimiento a las consolidaciones.

- Consultar la bitácora de aplicación y de base de datos.

- Revisar intentos de acceso y eventos de seguridad.

- Registrar pruebas de usabilidad.

- Gestionar liquidaciones a artesanos.

- Descargar reportes de ventas y comisiones en CSV.

### 🔌 API híbrida y servicios
La API construida con **FastAPI** permite:

- Autenticación con JWT y verificación de contraseñas PBKDF2.

- Operaciones CRUD sobre **PostgreSQL**.

- Operaciones CRUD sobre **MongoDB**.

- Endpoints de integración para consultar el detalle híbrido de productos y pedidos.

- Actualización de estados de pedido y seguimiento con compensación si falla MongoDB.

- Health check de PostgreSQL y MongoDB.

El servicio **GraphQL** (Apollo Server + MongoDB) expone consultas y mutaciones para reseñas de productos, con registro de auditoría.

### 🔐 Autenticidad y trazabilidad
Al publicar una pieza se puede generar un certificado con código QR. El comprador escanea el código o lo escribe en la sección de autenticidad y consulta:

- El taller y la comunidad de origen.

- La técnica artesanal y el material principal.

- El relato cultural de la pieza.

- El aviso de propiedad colectiva.

### 💳 Pagos y logística
- Los pagos se procesan en **modo sandbox**; no se realizan cargos reales.

- Se genera una guía por taller cuando el pedido incluye piezas de varios artesanos.

- La administración puede consolidar guías con el mismo origen y destino.

- Si el taller no es centro de acopio, la ruta puede pasar por Xicotepec para reducir costo y emisiones.

### 🔄 Flujo de compra previsto
1. El comprador explora el catálogo y elige una pieza.

2. Agrega la pieza al carrito y revisa cantidades.

3. Selecciona una dirección y un método de pago.

4. Confirma el pedido y recibe una confirmación.

5. El sistema registra el pedido, el pago y la guía correspondiente.

6. El comprador consulta el seguimiento y verifica la autenticidad.

7. El artesano actualiza el estado del artículo y la administración consolida la logística.

### 🔄 Flujo del artesano previsto
1. Registra su taller y completa su perfil.

2. Publica sus primeras piezas con fotos, precio, inventario y técnica.

3. Recibe pedidos y actualiza su estado.

4. Consulta sus liquidaciones y su desglose.

5. Mantiene actualizado su relato cultural y sus datos de cobro.

### 🔄 Flujo administrativo previsto
1. Revisa indicadores y pedidos recientes.

2. Verifica talleres y modera productos.

3. Confirma pagos y gestiona cancelaciones.

4. Consolida guías y actualiza su estado.

5. Revisa bitácora, seguridad y reportes.

[Volver al índice](#indice)

---

<a id="alcance"></a>

## 📚 9. Alcance de la primera versión
| Elemento | Alcance previsto |
|---|---|
| Catálogo y búsqueda | Categorías, regiones, precio, ordenamiento y paginación. |
| Cuentas y roles | Cliente, artesano y administrador. |
| Carrito y checkout | Direcciones, métodos de pago y confirmación. |
| Pedidos | Registro, detalle, seguimiento y cancelación. |
| Autenticidad | Certificados con QR y verificación pública. |
| Panel del artesano | Productos, pedidos, liquidaciones y perfil. |
| Panel administrativo | Usuarios, moderación, pedidos, pagos, logística, bitácora, seguridad, usabilidad y reportes. |
| Liquidaciones | Comisión por línea de pedido y desglose bruto/comisión/neto. |
| Logística | Guías por taller y consolidación por ruta. |
| Seguridad | PBKDF2-SHA256, AES-256-GCM, CSRF, rate limit, cabeceras, auditoría y respaldos. |
| API híbrida | FastAPI, PostgreSQL, MongoDB y GraphQL. |
| Documentación | README, changelog, gestión de amenazas, pentest y operaciones. |

### Funciones fuera del alcance inicial
- Pagos reales con pasarela en producción.

- Aplicación móvil nativa.

- Recomendaciones o personalización con inteligencia artificial.

- Chat en tiempo real entre comprador y artesano.

- Multilenguaje.

- Facturación fiscal automatizada.

- Integración real con APIs de paqueterías.

- Diagnóstico automático de autenticidad o valuación de piezas.

Estas funciones no forman parte de los compromisos de la primera versión y podrán reconsiderarse en futuras etapas.

[Volver al índice](#indice)

---

<a id="arquitectura"></a>

## 🏗️ 10. Arquitectura del sistema
> Diagrama de arquitectura: <img src=images/DiagramaDeArquitectura/DiagramaDeArquitectura.webp>


### Componentes principales
1. **Aplicación web:** Node.js + Express + EJS, con sesiones almacenadas en MySQL y middleware de seguridad.

2. **Base de datos MySQL:** base `db_serrania_marketplace`, con 25 tablas (24 de negocio y `tb_logs`), 72 triggers y 24 vistas de trazabilidad.

3. **API híbrida FastAPI:** autenticación JWT, CRUD sobre PostgreSQL, CRUD sobre MongoDB y endpoints de integración.

4. **PostgreSQL:** datos relacionales de la API híbrida (productos, pedidos, envíos).

5. **MongoDB:** reseñas de productos, eventos de seguimiento y registros de auditoría.

6. **Servicio GraphQL:** Apollo Server sobre MongoDB para consultar y agregar reseñas.

7. **Docker y Docker Compose:** contenedores para PostgreSQL, pgAdmin, MongoDB, Mongo Express, API y GraphQL.

8. **GitHub Actions y Dependabot:** auditoría de dependencias npm y pip, y actualizaciones automatizadas.

9. **VPS:** entorno previsto para desplegar los servicios.




> **Nota:** el diagrama puede mostrar componentes previstos para autenticación, despliegue y monitoreo. Su presencia en la arquitectura no significa que ya estén implementados en producción.

[Volver al índice](#indice)

---

<a id="gestion-planificacion"></a>

## 📊 11. Gestión y planificación del proyecto
Esta sección presenta los diagramas utilizados para organizar, visualizar y dar seguimiento al desarrollo de Serranía Marketplace. Permiten comprender el flujo de trabajo del equipo y la distribución de las actividades durante las diferentes etapas del proyecto.

El trabajo se organiza en etapas incrementales: **análisis y definición**, **diseño de identidad e interfaces**, **desarrollo del marketplace**, **desarrollo de la API híbrida**, **pruebas de seguridad y usabilidad**, y **despliegue y documentación**.

<a id="workflow"></a>

### 🔄 Diagrama de Workflow
El diagrama de Workflow representa el flujo de trabajo del proyecto, mostrando las etapas, actividades, responsables y procesos que intervienen en el desarrollo, así como la relación entre el marketplace, los paneles, la API y la base de datos.

[Ver archivo HTML del diagrama de Workflow en GitHub](https://github.com/Obed-Vargas/Serrania-Marketplace/blob/Obed/documentacion/workflow/workflow-serrania-marketplace.html)

<a id="gantt"></a>

### 📅 Diagrama de Gantt
El diagrama de Gantt permite visualizar la planificación temporal del proyecto, incluyendo las actividades programadas, sus fechas de inicio y finalización, duración y organización por etapas.

Su objetivo es facilitar el seguimiento de las tareas y conocer el avance de las actividades establecidas para el desarrollo de Serranía Marketplace.

[Ver archivo HTML del diagrama de Gantt en GitHub](https://github.com/Obed-Vargas/Serrania-Marketplace/blob/Obed/documentacion/DiagramaDeGantt/diagramaDeGantt.html)

[Volver al índice](#indice)

---

<a id="tecnologias"></a>

## 🛠️ 12. Tecnologías propuestas
| Tecnología | Icono | Uso previsto |
|---|:---:|---|
| **Node.js 20+** | <img src="https://img.shields.io/badge/Node.js-20+-339933?logo=nodedotjs&logoColor=white" alt="Node.js"> | Runtime de la aplicación web y de los scripts de base de datos. |
| **Express 4** | <img src="https://img.shields.io/badge/Express-4.x-000000?logo=express&logoColor=white" alt="Express"> | Framework HTTP, rutas, middleware y sesiones. |
| **EJS** | <img src="https://img.shields.io/badge/EJS-Templates-B4CA65?logo=ejs&logoColor=black" alt="EJS"> | Vistas renderizadas en el servidor. |
| **MySQL 8** | <img src="https://img.shields.io/badge/MySQL-8.0-4479A1?logo=mysql&logoColor=white" alt="MySQL"> | Base de datos principal: catálogos, usuarios, productos, pedidos, pagos, logística y bitácora. |
| **JavaScript** | <img src="https://img.shields.io/badge/JavaScript-Language-F7DF1E?logo=javascript&logoColor=black" alt="JavaScript"> | Lógica del servidor, validaciones y comportamiento del cliente. |
| **HTML5 y CSS3** | <img src="https://img.shields.io/badge/HTML5-Markup-E34F26?logo=html5&logoColor=white" alt="HTML5"> <img src="https://img.shields.io/badge/CSS3-Styles-1572B6?logo=css3&logoColor=white" alt="CSS3"> | Estructura, sistema de diseño y experiencia visual. |
| **FastAPI** | <img src="https://img.shields.io/badge/FastAPI-API-009688?logo=fastapi&logoColor=white" alt="FastAPI"> | API híbrida, autenticación JWT y endpoints de integración. |
| **Python 3.12** | <img src="https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white" alt="Python"> | Runtime de la API y scripts de simulación. |
| **PostgreSQL 16** | <img src="https://img.shields.io/badge/PostgreSQL-16-4169E1?logo=postgresql&logoColor=white" alt="PostgreSQL"> | Datos relacionales de la API híbrida. |
| **MongoDB 7** | <img src="https://img.shields.io/badge/MongoDB-7.0-47A248?logo=mongodb&logoColor=white" alt="MongoDB"> | Reseñas, eventos de seguimiento y auditoría. |
| **GraphQL / Apollo Server** | <img src="https://img.shields.io/badge/GraphQL-Apollo_Server-E10098?logo=graphql&logoColor=white" alt="GraphQL"> | Consultas y mutaciones de reseñas sobre MongoDB. |
| **Docker y Docker Compose** | <img src="https://img.shields.io/badge/Docker-Containers-2496ED?logo=docker&logoColor=white" alt="Docker"> | Empaquetado y ejecución de PostgreSQL, pgAdmin, MongoDB, Mongo Express, API y GraphQL. |
| **Git y GitHub** | <img src="https://img.shields.io/badge/Git-Version_Control-F05032?logo=git&logoColor=white" alt="Git"> <img src="https://img.shields.io/badge/GitHub-Repository-181717?logo=github&logoColor=white" alt="GitHub"> | Control de versiones, respaldo del código y colaboración del equipo. |
| **GitHub Actions** | <img src="https://img.shields.io/badge/GitHub_Actions-CI-2088FF?logo=githubactions&logoColor=white" alt="GitHub Actions"> | Auditoría de dependencias npm y pip en cada cambio y semanalmente. |
| **VPS** | <img src="https://img.shields.io/badge/VPS-Hosting-6C5CE7" alt="VPS"> | Alojamiento previsto para la aplicación, la API y los servicios de datos. |

La aplicación web y la API se comunican por HTTP. **MySQL** es la base del marketplace; **PostgreSQL** y **MongoDB** sostienen la API híbrida y el servicio GraphQL. Los pagos se procesan en modo sandbox.

**GitHub Actions ejecuta `npm audit` y `pip-audit`; Dependabot propone actualizaciones para npm, pip y Docker. El despliegue en producción requerirá un entorno con TLS, variables de entorno seguras y respaldos cifrados.**

[Volver al índice](#indice)

---

<a id="roles"></a>

## 👥 13. Roles de usuario
![Diagrama de roles de usuario](documentacion/DiagramaDeRolesDeUsuario/DiagramaDeRoles.png)

Los roles diferencian los permisos de cada perfil:

| Rol | Permisos principales |
|---|---|
| **Cliente** | Explorar el catálogo, comprar, consultar sus pedidos y direcciones, cancelar pedidos y verificar autenticidad. |
| **Artesano** | Administrar su taller, publicar y editar piezas, atender pedidos, consultar liquidaciones y actualizar su perfil. |
| **Administrador** | Gestionar usuarios, verificar talleres, moderar productos, administrar pedidos y pagos, consolidar logística, revisar bitácora, seguridad, usabilidad, liquidaciones y reportes. |

Los permisos definitivos deberán coincidir con la implementación de la aplicación y las reglas de acceso del backend. El acceso a rutas administrativas exige sesión y rol autorizado; las respuestas no autorizadas se resuelven con redirección al login o con HTTP 403.

[Volver al índice](#indice)

---

<a id="productos"></a>

## 📱 14. Productos y diseño de interfaces
Esta sección reúne los recursos visuales que ayudan a comprender la experiencia propuesta antes de completar la implementación.

<a id="DiagramaGeneral"></a>

### 🗺️ Diagrama General Interactivo
[Ver diagrama general del proyecto en GitHub](https://github.com/Obed-Vargas/Serrania-Marketplace/blob/Obed/documentacion/workflow/workflow-serrania-marketplace.html)

<a id="sketches"></a>

### ✏️ Sketches de la aplicación
Ideas iniciales de las siete páginas principales del marketplace.

| Inicio | Catálogo de productos | Detalle del producto | Perfil del artesano |
|---|---|---|---|
| <img src="documentacion/diseñoFigma/sketches/1-Inicio.jpg" alt="Sketch de la página de inicio" width="150"> | <img src="documentacion/diseñoFigma/sketches/2-CatalogoProductos.jpg" alt="Sketch del catálogo de productos" width="150"> | <img src="documentacion/diseñoFigma/sketches/3DetallleProducto.jpg" alt="Sketch del detalle del producto" width="150"> | <img src="documentacion/diseñoFigma/sketches/4-perfilArtesano.jpg" alt="Sketch del perfil del artesano" width="150"> |

| Carrito y pago | Inicio de sesión | Panel del artesano | |
|---|---|---|---|
| <img src="documentacion/diseñoFigma/sketches/5-CarritoyPago.jpg" alt="Sketch del carrito y pago" width="150"> | <img src="documentacion/diseñoFigma/sketches/6-InicioSesion.jpg" alt="Sketch de inicio de sesión" width="150"> | <img src="documentacion/diseñoFigma/sketches/7-PanelArtesano.jpg" alt="Sketch del panel del artesano" width="150"> | |

<a id="backups"></a>

### 🗂️ Backups

| Inicio | Catálogo de productos | Detalle del producto | Perfil del artesano |
|---|---|---|---|
| <img src="documentacion/diseñoFigma/backups/1.jpg" alt="Backup de la página de inicio" width="150"> | <img src="documentacion/diseñoFigma/backups/2.jpg" alt="Backup del catálogo de productos" width="150"> | <img src="documentacion/diseñoFigma/backups/3.jpg" alt="Backup del detalle del producto" width="150"> | <img src="documentacion/diseñoFigma/backups/4.jpg" alt="Backup del perfil del artesano" width="150"> |

| Carrito y pago | Inicio de sesión | Panel del artesano | |
|---|---|---|---|
| <img src="documentacion/diseñoFigma/backups/5.jpg" alt="Backup del carrito y pago" width="150"> | <img src="documentacion/diseñoFigma/backups/6.jpg" alt="Backup de inicio de sesión" width="150"> | <img src="documentacion/diseñoFigma/backups/7.jpg" alt="Backup del panel del artesano" width="150"> | |

<a id="mockups"></a>

### 🖥️ Mockups

| Inicio | Catálogo de productos | Detalle del producto | Perfil del artesano |
|---|---|---|---|
| <img src="documentacion/diseñoFigma/mockups/1.jpg" alt="Mockup de la página de inicio" width="150"> | <img src="documentacion/diseñoFigma/mockups/2.jpg" alt="Mockup del catálogo de productos" width="150"> | <img src="documentacion/diseñoFigma/mockups/3.jpg" alt="Mockup del detalle del producto" width="150"> | <img src="documentacion/diseñoFigma/mockups/4.jpg" alt="Mockup del perfil del artesano" width="150"> |

| Carrito y pago | Inicio de sesión | Panel del artesano | |
|---|---|---|---|
| <img src="documentacion/diseñoFigma/mockups/5.jpg" alt="Mockup del carrito y pago" width="150"> | <img src="documentacion/diseñoFigma/mockups/6.jpg" alt="Mockup de inicio de sesión" width="150"> | <img src="documentacion/diseñoFigma/mockups/7.jpg" alt="Mockup del panel del artesano" width="150"> | |

<a id="prototipo"></a>

### 🚀 Prototipo

| Inicio | Catálogo de productos | Detalle del producto | Perfil del artesano |
|---|---|---|---|
| <img src="documentacion/diseñoFigma/prototipo/1.jpg" alt="Prototipo de la página de inicio" width="150"> | <img src="documentacion/diseñoFigma/prototipo/2.jpg" alt="Prototipo del catálogo de productos" width="150"> | <img src="documentacion/diseñoFigma/prototipo/3.jpg" alt="Prototipo del detalle del producto" width="150"> | <img src="documentacion/diseñoFigma/prototipo/4.jpg" alt="Prototipo del perfil del artesano" width="150"> |

| Carrito y pago | Inicio de sesión | Panel del artesano | |
|---|---|---|---|
| <img src="documentacion/diseñoFigma/prototipo/5.jpg" alt="Prototipo del carrito y pago" width="150"> | <img src="documentacion/diseñoFigma/prototipo/6.jpg" alt="Prototipo de inicio de sesión" width="150"> | <img src="documentacion/diseñoFigma/prototipo/7.jpg" alt="Prototipo del panel del artesano" width="150"> | |

[Abrir diseño en Figma](https://www.figma.com/design/HH7XlNuee9bQJTBNHwUg6G/serrania?node-id=5-3&p=f&t=ugR2h2MPUBK4oy9s-0)

[Volver al índice](#indice)

---

<a id="business-model-canvas"></a>

## 🧩 15. Business Model Canvas
El proyecto cuenta con un **Business Model Canvas interactivo** que organiza los nueve bloques principales del modelo de negocio:

1. **Segmentos de clientes:** talleres artesanales, compradores de artesanías, comunidades y aliados institucionales.

2. **Propuesta de valor:** compra directa, precio justo, autenticidad verificable, logística consolidada y seguridad.

3. **Canales:** sitio web, redes sociales, ferias artesanales, centros de acopio, alianzas con instituciones y códigos QR de los certificados.

4. **Relaciones con clientes:** autoservicio en la plataforma, soporte cercano, contenido del taller y certificados de autenticidad.

5. **Fuentes de ingresos:** comisión por venta (configurable, por defecto 8%), servicios de certificación y posibles convenios o licencias con aliados.

6. **Recursos clave:** plataforma web, bases de datos, red de talleres, marca, equipo de desarrollo y operación, y procesos logísticos.

7. **Actividades clave:** desarrollo y mantenimiento, curaduría de catálogo, verificación de talleres, logística, soporte, difusión y evaluación.

8. **Socios clave:** talleres y comunidades, paqueterías, pasarela de pagos, instituciones educativas y culturales, y centros de acopio.

9. **Estructura de costos:** desarrollo, hosting y VPS, pasarela de pagos, logística, soporte, marketing y mantenimiento.

Cada bloque explica su significado, su relación con los demás elementos y su aplicación al proyecto.

El modelo contempla una posible estrategia de ingresos mediante una comisión por venta y convenios con aliados. Los precios, costos, alianzas y previsiones económicas son **hipótesis que deberán validarse** antes de considerarse resultados reales.

[Ver archivo HTML del Business Model Canvas en GitHub](https://github.com/Obed-Vargas/Serrania-Marketplace/blob/Obed/documentacion/ModelBusinesCanvas/ModelBusinesCanvas.html)

<a id="presupuesto-proyecto"></a>

### 💰 Presupuesto del proyecto
Este apartado reúne el documento de presupuesto de Serranía Marketplace, donde se presenta la estimación de los recursos necesarios para su implementación, incluyendo equipo de trabajo, herramientas, infraestructura tecnológica, alojamiento y otros costos operativos considerados.

![Presupuesto del proyecto Serranía Marketplace](documentacion/presupuestodelproyecto/presupuesto.png)

[Volver al índice](#indice)

---

<a id="evaluacion"></a>

## 🧪 16. Evaluación del proyecto
Para comprobar la propuesta se plantea evaluar los siguientes aspectos:

- **Funcionamiento:** catálogo, carrito, checkout, registro de pedidos, paneles de artesano y administración, certificados y liquidaciones.

- **Seguridad:** revisión de controles OWASP, pruebas de acceso sin sesión, roles insuficientes, CSRF, inyección SQL y XSS; análisis estático y auditoría de dependencias.

- **Usabilidad:** claridad de instrucciones, navegación, tiempos de tarea, necesidad de ayuda y satisfacción, registrados en el módulo de pruebas de usabilidad.

- **Autenticidad:** verificación del certificado QR, datos del taller, técnica y comunidad de origen.

- **Logística:** consolidación de guías, rutas, costos y tiempos de entrega.

- **Utilidad:** observaciones de artesanos, compradores y administradores durante pruebas piloto.

- **Rendimiento y disponibilidad:** tiempos de respuesta, health checks y comportamiento ante fallos de PostgreSQL o MongoDB.

Los resultados permitirán corregir problemas y ajustar la propuesta. **No se consideran demostradas mejoras de aprendizaje, ventas o impacto social antes de realizar la evaluación con usuarios.** Las pruebas dinámicas de seguridad deberán ejecutarse en un entorno de staging con datos ficticios.

[Volver al índice](#indice)

---

<a id="ods-8"></a>

## 🌎 17. Relación con el ODS 8: Trabajo decente y crecimiento económico
Serranía Marketplace se relaciona principalmente con el **Objetivo de Desarrollo Sostenible 8**, que busca promover el crecimiento económico sostenido, inclusivo y sostenible, el empleo pleno y productivo y el trabajo decente para todas las personas.

La contribución prevista del proyecto se centra en:

- **Generar ingresos directos para talleres artesanales**, con una comisión transparente y liquidaciones claras.

- **Reducir la dependencia de intermediarios**, para que el valor de la pieza permanezca en la comunidad.

- **Fortalecer la economía local** de la Sierra Norte de Puebla.

- **Reconocer el trabajo artesanal** mediante certificados de autenticidad y relatos culturales.

- **Promover la igualdad de género** (ODS 5), ya que muchos talleres están liderados por mujeres.

- **Contribuir a la reducción de desigualdades** (ODS 10) y a la producción y consumo responsables (ODS 12).

🔗 [Consultar los Objetivos de Desarrollo Sostenible — Naciones Unidas](https://sdgs.un.org/goals)

[Volver al índice](#indice)

---

<a id="estado"></a>

## 📍 18. Estado del proyecto
El trabajo documentado comprende:

- La definición de la propuesta de marketplace artesanal.

- La identidad visual y el sistema de diseño.

- El modelo de negocio y la estructura de costos.

- La base de datos MySQL con tablas, triggers, vistas de trazabilidad y datos demo.

- La aplicación web con marketplace público, panel del artesano y panel administrativo.

- La API híbrida FastAPI con PostgreSQL, MongoDB y el servicio GraphQL.

- La documentación de gestión de amenazas, hacking ético y operaciones.

- La auditoría de dependencias en GitHub Actions y la configuración de Dependabot.

La aplicación web y la API forman parte del desarrollo previsto y **no deben interpretarse como funcionalidades terminadas** si aún no han sido implementadas y probadas. Los pagos operan en modo sandbox.

### Etapas pendientes
- Validación del diseño con artesanos y compradores.

- Pruebas funcionales completas del flujo de compra y de los paneles.

- Pruebas dinámicas de seguridad en staging.

- Integración de una pasarela de pagos real.

- Integración con paqueterías y validación de rutas consolidadas.

- Despliegue en producción con TLS, respaldos y monitoreo.

- Evaluación de usabilidad y de impacto con usuarios.

[Volver al índice](#indice)

---

<a id="equipo"></a>

## 👨‍💻 19. Integrantes del proyecto
### 🧑‍🤝‍🧑 Equipo BitMasters
**UTXJ · Formulación de Proyectos de Tecnología · 7° B**

| Integrante | Rol en el proyecto |
|---|---|
| <img src="documentacion/DiagramaDeGantt/fotosIntegrantes/Obed.jpeg" alt="Obed Vargas Luna" width="56"> **Obed Vargas Luna** | Líder de equipo · 240145 |
| <img src="documentacion/DiagramaDeGantt/fotosIntegrantes/Osmar.jpeg" alt="Osmar Gael Ortega Lucas" width="56"> **Osmar Gael Ortega Lucas** | Sublíder · 240036 |
| <img src="documentacion/DiagramaDeGantt/fotosIntegrantes/Dorian.jpeg" alt="Víctor Dorian Barrios Franco" width="56"> **Víctor Dorian Barrios Franco** | Marketplace Web · 240065 |
| <img src="documentacion/DiagramaDeGantt/fotosIntegrantes/Jorge.jpeg" alt="Jorge Eloy González López" width="56"> **Jorge Eloy González López** | Paneles y Logística · 240456 |
| <img src="documentacion/DiagramaDeGantt/fotosIntegrantes/Yaneth.jpeg" alt="Yaneth Garrido Hernández" width="56"> **Yaneth Garrido Hernández** | Bases de datos · 240629 |
| <img src="documentacion/DiagramaDeGantt/fotosIntegrantes/Luis.jpeg" alt="Luis Ángel Hernández Hernández" width="56"> **Luis Ángel Hernández Hernández** | API híbrida y Docker · 240492 |
| <img src="documentacion/DiagramaDeGantt/fotosIntegrantes/Jessica.jpeg" alt="Jessica Cruz Barona" width="56"> **Jessica Cruz Barona** | Seguridad y QA · 240491 |

[Volver al índice](#indice)

---

<div align="center">

### 🌿 COMPRAR DIRECTO CAMBIA VIDAS. CADA PIEZA TIENE UNA HISTORIA.
</div>

---

<div align="center">

### 🧵 SERRANÍA MARKETPLACE
**ARTESANÍA · ORIGEN · COMERCIO JUSTO**

**Cada pieza lleva el nombre de quien la hizo.**

<br>

<img src="images/logoSerrania/LogoSerrania.webp" width="180" alt="Serranía Marketplace"/>

<br>

### ✨ ¡GRACIAS POR APOYAR A LOS TALLERES DE LA SIERRA! ✨
**DESARROLLADO POR BITMASTERS**

<sub>NODE.JS · EXPRESS · MYSQL &nbsp; | &nbsp; EXPERIENCIA WEB</sub>

<br>

<sub>© 2026 BitMasters · Todos los derechos reservados.</sub>

</div>
