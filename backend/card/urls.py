from django.urls import path
from . import views

urlpatterns = [
    # ViewSet routes (if using routers)
    path('', views.CardListCreateView.as_view(), name='card-list'),
    path('<int:pk>/', views.CardDetailView.as_view(), name='card-detail'),
    
    # Custom function-based view routes
    path('<int:card_id>/qr/', views.generate_qr_code, name='generate_qr'),
    path('<int:card_id>/qr/download/', views.download_qr_code, name='download_qr'),
    path('<int:card_id>/vcard/download/', views.download_vcard, name='download_vcard'),
    path('<int:card_id>/share/', views.get_share_data, name='share_data'),
    path('<int:card_id>/share/track/', views.track_card_share, name='track_share'),
]