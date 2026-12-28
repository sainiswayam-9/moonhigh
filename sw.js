self.addEventListener('push',event=>{
 const {body,tag}=event.data.json()
 event.waitUntil(self.registration.showNotification('Moonhigh',{body,tag}))
})
self.addEventListener('notificationclick',event=>{
 event.notification.close()
 event.waitUntil(clients.matchAll({type:'window',includeUncontrolled:true}).then(w=>w[0]?w[0].focus():clients.openWindow('/')))
})
