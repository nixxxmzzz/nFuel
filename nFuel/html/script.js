const pricePerLiter = 2.5; // juste pour affichage dans la NUI, le vrai prix utilisé côté serveur (Config.PricePerLiter)

window.addEventListener("message", function(event){
    if(event.data.action === "openFuelUI"){
        document.body.style.display = "flex";
        let currentFuel = event.data.currentFuel || 0;

        // max 100 - currentFuel
        let maxAddable = 100 - currentFuel;

        const slider = document.getElementById("fuelRange");
        slider.max = maxAddable;
        slider.value = Math.min(slider.value, maxAddable);

        document.getElementById("fuelValue").innerText = slider.value + " L";
        document.getElementById("fuelPrice").innerText = (slider.value * pricePerLiter).toFixed(2) + " $";
    }
});

function updateFuelInfo() {
    const liters = parseInt(document.getElementById("fuelRange").value, 10);
    document.getElementById("fuelValue").innerText = liters + " L";
    document.getElementById("fuelPrice").innerText = (liters * pricePerLiter).toFixed(2) + " $";
}

document.getElementById("fuelRange").addEventListener("input", updateFuelInfo);

document.getElementById("confirm").addEventListener("click", function(){
    const liters = parseInt(document.getElementById("fuelRange").value, 10);

    fetch(`https://${GetParentResourceName()}/buyFuel`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ liters: liters })
    });

    // fermer la NUI localement (comme avant)
    document.body.style.display = "none";
});

document.getElementById("cancel").addEventListener("click", function(){
    fetch(`https://${GetParentResourceName()}/closeUI`, {
        method: "POST",
        headers: { "Content-Type": "application/json" }
    });
    document.body.style.display = "none";
});