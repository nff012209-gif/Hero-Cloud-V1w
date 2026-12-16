# Hero Cloud V1 — Installation Guide

यह गाइड `Hero-Cloud-V1.sh` के लिए है। यह इंस्टॉलर सर्वर पर सिस्टम पैकेज और सेवाएँ बदल सकता है। इसे केवल अपने VPS/सर्वर पर चलाएँ, जिसका आपको प्रशासनिक अधिकार है।

## 1. आवश्यकताएँ

- Ubuntu 22.04 या 24.04, अथवा Debian 12 या 13
- 64-bit AMD64/x86_64 सर्वर
- Root या sudo access
- इंटरनेट कनेक्शन
- Panel/Wings सेटअप के लिए अपना domain और DNS access
- पर्याप्त RAM, CPU और disk space (आपके चुने हुए modules के अनुसार)

**ध्यान दें:** इस संस्करण की मुख्य OS जाँच Debian 11 को स्वीकार नहीं करती। Debian 11 पर चलाने की कोशिश न करें।

## 2. फाइल सर्वर पर अपलोड करें

`Hero-Cloud-V1.sh` को अपने VPS पर अपलोड करें। उदाहरण के लिए, यदि फाइल `/root/` में है:

```bash
cd /root
ls -l Hero-Cloud-V1.sh
```

## 3. इंस्टॉलर चलाएँ

```bash
chmod +x Hero-Cloud-V1.sh
sudo bash Hero-Cloud-V1.sh
```

अगर आप पहले से root user हैं, तो `sudo` की जरूरत नहीं है:

```bash
bash Hero-Cloud-V1.sh
```

## 4. मेनू का उपयोग

इंस्टॉलर के मुख्य मेनू में उपलब्ध विकल्प चुनें। स्क्रीन पर दिखाई देने वाले निर्देशों का पालन करें। कुछ modules इस संस्करण में अभी `COMING SOON` हैं; उन्हें उपलब्ध/काम करने वाला न मानें।

- VPS menu: इस build में Incus/LXC container creator का विकल्प उपलब्ध है; यह KVM VM creator नहीं है।
- Panel menu: Pterodactyl से संबंधित install/update/uninstall विकल्प उपलब्ध हो सकते हैं।
- Wings menu: पहले Panel में node बनाकर उससे मिला configuration अपने सर्वर पर लागू करें।
- DNS/Cloudflare: केवल अपने domain और अपने Cloudflare account/token का उपयोग करें।
- Theme: केवल तभी लागू होगा जब installed Panel में आवश्यक theme command मौजूद हो।

## 5. Domain और DNS

Pterodactyl installation से पहले अपने domain का DNS सही server IPv4 पर point करें। इंस्टॉलर की जाँच के अनुसार DNS record को Cloudflare proxy के बजाय DNS-only रखना पड़ सकता है। बदलाव करने से पहले domain और IP दोबारा जाँचें।

Cloudflare API token को केवल आवश्यक permissions दें और जहाँ संभव हो उसे एक ही zone तक सीमित रखें। Tunnel token या API token किसी के साथ साझा न करें।

## 6. Update और Uninstall से पहले

- पहले Panel database, configuration और server data का backup लें।
- Update से पहले maintenance window रखें; update के दौरान सेवा प्रभावित हो सकती है।
- Uninstall विकल्प चुनने से पहले स्क्रीन पर दिखने वाली कार्रवाई ध्यान से पढ़ें। इस build का Pterodactyl uninstall panel directory और `pteroq` service हटाता है; database, DB user, Wings और server files को preserve करने का इरादा है। फिर भी uninstall से पहले पूरा backup अनिवार्य रखें।
- किसी भी command को बिना समझे दूसरे production server पर न चलाएँ।

## 7. समस्या जाँच

सेवा की स्थिति देखने के लिए संबंधित systemd service का नाम पता करके चलाएँ:

```bash
systemctl --failed
journalctl -xe --no-pager
```

Pterodactyl/Wings की समस्या में संबंधित service logs देखें। Cloudflare Tunnel के लिए:

```bash
systemctl status cloudflared --no-pager
journalctl -u cloudflared -n 50 --no-pager
```

## 8. सुरक्षा

- निजी GitHub repository के access token, SSH password, Discord token, Cloudflare token या अन्य secrets को script, README, screenshot या public issue में न डालें।
- किसी अनजान स्रोत से मिली script को root के रूप में चलाने से पहले जाँचें।
- यह community installer है; production उपयोग से पहले staging VPS पर परीक्षण करें।

---

**Project:** Hero Cloud V1  
**Installer file:** `Hero-Cloud-V1.sh`
