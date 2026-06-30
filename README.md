# 🛡️ WAF/Application Gateway: Creación Masiva de Reglas y Listeners

Este script automatiza la creación de Health Probes, configuraciones de backend (HTTP Settings), listeners (HTTP/HTTPS) y reglas de enrutamiento en un **Azure Application Gateway**, todo ello para una lista de sitios web.

El proceso está diseñado para simplificar el alta de múltiples sitios que comparten un mismo certificado SSL/TLS y un mismo pool de servidores backend.

---

## 📋 Prerrequisitos

### 🔑 Autenticación en Azure

Antes de ejecutar el script, debe estar autenticado en Azure CLI. El script está diseñado para ser ejecutado en un entorno que ya tenga sesión de Azure CLI iniciada.

1.  **Inicie sesión en Azure:**
    ```bash
    az login
    ```

2.  **Verifique la suscripción activa:**
    ```bash
    az account show
    ```

3.  **Si no está en la suscripción correcta, cámbiela:**
    ```bash
    az account set --subscription "<Nombre o ID de la suscripción>"
    ```
---
### 🖥️ Política de Ejecución de PowerShell

Si el script falla con un error de ejecución, es posible que deba cambiar la política de ejecución de PowerShell para su usuario actual:

```powershell
Set-ExecutionPolicy -ExecutionPolicy Unrestricted -Scope CurrentUser
```

---

## ⚙️ Configuración del Script (Variables)

Antes de ejecutar el script, revise y modifique las siguientes variables en la sección de configuración para adaptarlas a su entorno.

### 🏗️ Variables del Application Gateway

| Variable | Descripción | Ejemplo |
| :--- | :--- | :--- |
| `$AppGwName` | Nombre del recurso de Application Gateway. | `"agw-dmz-conn-eastus-01"` |
| `$AppGwRG` | Grupo de recursos donde se encuentra el Application Gateway. | `"rg-applicationgateways-conn-eastus-01"` |
| `$AppGwPrivateFEIP` | Nombre de la configuración de IP frontal (frontend) que se utilizará para los listeners. Generalmente es una IP privada. | `"appGwPrivateFrontendIp"` |
| `$AppGwHTTPSPort` | Nombre del puerto frontal para tráfico HTTPS (443). | `"port_443"` |
| `$AppGwHTTPPort` | Nombre del puerto frontal para tráfico HTTP (80). | `"port_80"` |
| `$ListenerCert` | Nombre del **certificado SSL** asociado al sitio, que ya debe estar cargado en el Application Gateway previamente. | `"wildcard-certf.cl"` |

### 🌐 Variables de los Sitios

| Variable | Descripción | Ejemplo |
| :--- | :--- | :--- |
| **`$SiteList`** | **Lista de nombres de dominio (hostnames)** para los cuales se crearán las reglas. El script itera sobre esta lista. | `@( "probe.dominio.cl", "ejemplo.dominio.cl" )` |
| `$BPName` | Nombre del **pool de servidores backend** al que se dirigirá el tráfico. | `"bp-qa-erpmngsrv01"` |
| `$BPAddresses` | Dirección o direcciones IP del servidor(es) backend. | `"192.168.21.180"` |
| `$CreateHTTPRedirect` | **Booleano** que controla si se crea una regla de redirección de HTTP a HTTPS. | `$True` |
| `$RulePriority` | **Número inicial** para la prioridad de las reglas. El script asignará prioridades incrementales. | `500` |

---

## 🚀 Funcionamiento del Script

El script ejecuta los siguientes pasos para cada dominio en la lista `$SiteList`.

1.  **Define el Pool de Backend:** Crea un nuevo pool de backend con la dirección IP especificada.
    ```powershell
    az network application-gateway address-pool create ...
    ```
<br>

2.  **Ciclo para cada sitio:**
    *   **Crea una Health Probe(Sonda de Salud):** Configura una sonda HTTPS para verificar la disponibilidad del backend.
    *   **Crea una Configuración de Backend (HTTP Settings):** Define cómo conectarse al backend (puerto 443, HTTPS, tiempo de espera, y asociación con la sonda).
    *   **Crea un Listener HTTPS:** Escucha en el puerto 443 para el nombre de host especificado y le asigna el certificado SSL.
    *   **Crea una Regla de Enrutamiento (Rule):** Conecta el listener HTTPS con el backend setting y el pool de backend.
<br>

3.  **Redirección HTTP a HTTPS (Opcional):** Si `$CreateHTTPRedirect` es `$True`:
    *   Crea un listener HTTP para el mismo nombre de host en el puerto 80.
    *   Crea una configuración de redirección (Redirect Config) que apunta al listener HTTPS.
    *   Crea una regla de enrutamiento que redirige todo el tráfico HTTP hacia la versión HTTPS.

---

## ▶️ Ejecución del Script

1.  Guarde el script con extensión `.ps1`, por ejemplo: `Crea_Reglas_en_WAF.ps1`.
2.  Abra **PowerShell** o **Azure Cloud Shell**.
3.  Navegue hasta la ubicación del script.
4.  Ejecute el script:

    ```powershell
    .\Crea_Reglas_en_WAF.ps1
    ```

> **⚠️ Advertencia:** Al crear o modificar reglas en un Application Gateway, se produce un breve período de inactividad mientras se actualiza la configuración. Para aplicar los cambios inmediatamente, ejecute el siguiente comando:

```powershell
# Detener el Application Gateway
Stop-AzApplicationGateway -Name $AppGwName -ResourceGroupName $AppGwRG

# Iniciar el Application Gateway para aplicar cambios
Start-AzApplicationGateway -Name $AppGwName -ResourceGroupName $AppGwRG
```

---

## 🔧 Personalización y Mantenimiento

### Agregar un Nuevo Sitio
1.  Añada el nuevo nombre de dominio a la lista `$SiteList`:

    ```powershell
    $SiteList = @(
        "probe.dominio.cl",
        "ejemplo.dominio.cl",
        "nuevo-sitio.dominio.cl"  # Nuevo sitio agregado
    )
    ```
2.  Ejecute el script. Este creará las sondas, listeners y reglas para los nuevos sitios sin afectar a los existentes.

### Cambiar la Dirección del Backend
1.  Modifique la variable `$BPAddresses` con la nueva IP o lista de IPs:

    ```powershell
    $BPAddresses = "192.168.21.185,192.168.21.186"  # Múltiples IPs
    ```
2.  El pool de backend será actualizado.

---

## 📚 Glosario de Términos

| Término | Definición |
| :--- | :--- |
| **Azure Application Gateway** | Un balanceador de carga de tráfico web (capa 7) que permite gestionar el tráfico a sus aplicaciones web. Ofrece funcionalidades como enrutamiento basado en URL, afinidad de sesión, y terminación SSL. |
| **Listener** | Entidad que escucha las solicitudes entrantes en un puerto específico (80 o 443) y un nombre de host. |
| **Health Probe** | Mecanismo que el Application Gateway utiliza para comprobar el estado de los servidores backend y enrutar el tráfico solo a los que están sanos. |
| **HTTP Settings** | Configuración que define cómo el Application Gateway se comunica con los servidores backend (puerto, protocolo, tiempo de espera, etc.). |
| **Backend Pool** | Conjunto de servidores (IPs, FQDNs o VMSS) que alojan las aplicaciones. |
| **Rule** | Asociación entre un listener, un backend pool y su configuración, definiendo cómo se enruta el tráfico. |
| **Azure CLI** | Herramienta de línea de comandos multiplataforma para gestionar recursos de Azure. |
| **Azure Cloud Shell** | Un shell interactivo autenticado y accesible desde el navegador para la gestión de recursos de Azure. |
| **WAF (Web Application Firewall)** | Un firewall para aplicaciones web que protege de vulnerabilidades comunes. |

---
Mario Fribla
***Ingeniero Cloud***