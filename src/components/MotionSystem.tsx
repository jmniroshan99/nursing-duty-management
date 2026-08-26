import React from 'react';

export const FadeIn=({children}:{children:React.ReactNode})=><div className='card'>{children}</div>;
export const AnimatedCard=FadeIn;
export const SlideUp=FadeIn;
export const GlassGlow=({children}:{children:React.ReactNode})=><div className='glass'>{children}</div>;
export const PageTransition=FadeIn;
export const FloatingBackground=({children}:{children:React.ReactNode})=><>{children}</>;
export const LoadingAnimation=()=> <div>Loading...</div>;
export const SuccessAnimation=()=> <div>Success</div>;
