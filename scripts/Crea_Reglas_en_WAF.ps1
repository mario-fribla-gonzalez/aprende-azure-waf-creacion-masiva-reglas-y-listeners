# Primero:
# az login

# Verificar en que Subscripción estas conectado.
# az account show

# Si no estas en la Subscripción que corresponde, sino cambiar con:
# az account set --subscription "<nombre> o <ID sunscripción>"
# az account show

# Si da error de Ejecución est Powershell, ejecutar:
# Set-ExecutionPolicy -ExecutionPolicy Unrestricted -Scope CurrentUser

$AppGwName = "agw-dmz-conn-eastus-01"
$AppGwRG= "rg-applicationgateways-conn-eastus-01"
$AppGwPrivateFEIP = "appGwPrivateFrontendIp"
$AppGwHTTPSPort = "port_443"
$AppGwHTTPPort = "port_80"

# Colocar el nom,bre del certificado asociado al sitio.
$ListenerCert = "wildcard-dominio.cl" 

[switch]$CreateHTTPRedirect = $True
# Remember to Start Application Gateway: 
# $Get-AzApplicationGateway -Name agw-dmz-conn-eastus-01 | Start-AzApplicationGateway
#-------------------CHANGE THESE VALUES--------------
# Start value for first rule of the list
[int]$RulePriority = 500

# Lista de sitios a crear asociado al certificado.
$SiteList = @(
    "probe.dominio.cl",
	"ejemplo.dominio.cl"
)
$BPName = "bp-qa-erpmng01"
$BPAddresses = "192.168.21.180"
#-----------------------------------------------------
#Backend Pool
az network application-gateway address-pool create `
    --gateway-name $AppGwName `
    --resource-group $AppGwRG `
    --name $BPName `
    --servers $BPAddresses
	
Foreach ($SiteHostName in $SiteList) {
    # Health-Probe Variables
    $HPName = "hp-$SiteHostName"
    
    # Backend Setting Variables
    $BSName = "bs-$SiteHostName"
    
    # HTTPS Variables
    $ListenerHTTPSName = "lst-https-$SiteHostName"
    $RoutingRuleHTTPSName = "rr-https-$SiteHostName"
    
    # HTTP Variables
    $ListenerHTTPName = "lst-http-$SiteHostName"
    $RedirectConfigName = "rc-http-$SiteHostName"
    $RoutingRuleHTTPName = "rr-http-$SiteHostName"

    # Health-Probe
    az network application-gateway probe create  `
        --resource-group $AppGwRG `
        --gateway-name $AppGwName `
        --name $HPName `
        --protocol https `
        --host $SiteHostName `
        --path / `
        --interval 30 `
        --timeout 30 `
        --threshold 3 `
        --match-status-codes 200-399
    
        # Backend Setting
    az network application-gateway http-settings create `
        --resource-group $AppGwRG `
        --gateway-name $AppGwName `
        --name $BSName `
        --port 443 `
        --protocol Https `
        --cookie-based-affinity Disabled `
        --timeout 30 `
        --probe $HPName
    
        # Listener HTTPS
    az network application-gateway http-listener create `
        --name $ListenerHTTPSName `
        --frontend-ip $AppGwPrivateFEIP `
        --frontend-port $AppGwHTTPSPort `
        --resource-group $AppGwRG `
        --gateway-name $AppGwName `
        --ssl-cert $ListenerCert `
        --host-name $SiteHostName
    
        # Rule HTTPS to Backend Pool
    az network application-gateway rule create `
        --resource-group $AppGwRG `
        --gateway-name $AppGwName `
        --name $RoutingRuleHTTPSName `
        --http-listener $ListenerHTTPSName `
        --http-settings $BSName `
        --rule-type Basic `
        --priority $RulePriority `
        --address-pool $BPName
    
        If ($CreateHTTPRedirect) {
        # Listener HTTP
        az network application-gateway http-listener create `
            --resource-group $AppGwRG `
            --gateway-name $AppGwName `
            --name $ListenerHTTPName `
            --frontend-ip $AppGwPrivateFEIP `
            --frontend-port $AppGwHTTPPort `
            --host-name $SiteHostName
        # HTTP Redirect Config
        az network application-gateway redirect-config create `
            --resource-group $AppGwRG `
            --gateway-name $AppGwName `
            --name $RedirectConfigName `
            --type Permanent `
            --include-path true `
            --include-query-string true `
            --target-listener $ListenerHTTPSName
        # Rule HTTP Listener to HTTPS Listener
        az network application-gateway rule create `
            --resource-group $AppGwRG `
            --gateway-name $AppGwName `
            --name $RoutingRuleHTTPName `
            --http-listener $ListenerHTTPName `
            --redirect-config $RedirectConfigName `
            --rule-type Basic `
            --priority $($RulePriority + 5)
    }
    $RulePriority += 10
}

exit 0

